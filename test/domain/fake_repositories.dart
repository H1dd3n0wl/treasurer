import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/backup_repository.dart';
import 'package:treasurer/domain/repositories/balance_repository.dart';
import 'package:treasurer/domain/repositories/categories_repository.dart';
import 'package:treasurer/domain/repositories/daily_rate_repository.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';
import 'package:treasurer/domain/repositories/threshold_alert_sender.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:uuid/uuid.dart';

/// Простые in-memory заглушки репозиториев для юнит-тестов домена.
/// Ведут себя как «идеальная БД»: хранят списки, мягкое удаление = удаление
/// из списка живых.
const _uuid = Uuid();

class FakeAccountsRepository implements AccountsRepository {
    FakeAccountsRepository({
        required this.main,
        required this.buffer,
        List<Account> others = const [],
    })  : _others = List.of(others);

    final Account main;
    final Account buffer;
    final List<Account> _others;

    @override
    Future<List<Account>> getAllLive() async => [main, buffer, ..._others];

    @override
    Future<Account?> getById(String id) async {
        for (final account in [main, buffer, ..._others]) {
            if (account.id == id) return account;
        }
        return null;
    }

    @override
    Future<Account> getMain() async => main;

    @override
    Future<Account> getBuffer() async => buffer;

    @override
    Future<void> add(Account account) async => _others.add(account);

    @override
    Future<void> update(Account account) async {
        final index = _others.indexWhere((a) => a.id == account.id);
        if (index != -1) _others[index] = account;
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) async =>
        _others.removeWhere((a) => a.id == id);
}

class FakeCategoriesRepository implements CategoriesRepository {
    FakeCategoriesRepository([List<Category>? seed])
        : _live = seed == null ? <Category>[] : List.of(seed);

    /// Живые категории.
    final List<Category> _live;

    /// Мягко удалённые — хранятся отдельно, чтобы различать soft/hard.
    final List<Category> _removed = [];

    /// Все категории (живые + удалённые) — для тестов и имён в истории.
    List<Category> get categories => [..._live, ..._removed];

    @override
    Future<List<Category>> getAllLive() async => List.of(_live);

    @override
    Future<List<Category>> getAllIncludingDeleted() async =>
        [..._live, ..._removed];

    @override
    Future<List<Category>> getByKind(CategoryKind kind) async =>
        _live.where((c) => c.kind == kind && !c.isHidden).toList();

    @override
    Future<Category?> getById(String id) async {
        for (final category in categories) {
            if (category.id == id) return category;
        }
        return null;
    }

    @override
    Future<void> add(Category category) async => _live.add(category);

    @override
    Future<void> update(Category category) async {
        final removedIndex = _removed.indexWhere((c) => c.id == category.id);
        if (removedIndex != -1) {
            // Воскрешение: обновлённая категория без deletedAt
            // возвращается в живые.
            if (category.deletedAt == null) {
                _removed.removeAt(removedIndex);
                _live.add(category);
            } else {
                _removed[removedIndex] = category;
            }
            return;
        }
        final index = _live.indexWhere((c) => c.id == category.id);
        if (index != -1) _live[index] = category;
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) async {
        final index = _live.indexWhere((c) => c.id == id);
        if (index == -1) return;
        final category = _live.removeAt(index);
        _removed.add(Category(
            id: category.id,
            name: category.name,
            kind: category.kind,
            icon: category.icon,
            color: category.color,
            isBuiltIn: category.isBuiltIn,
            isHidden: category.isHidden,
            sortOrder: category.sortOrder,
            deletedAt: at.millisecondsSinceEpoch,
        ));
    }

    @override
    Future<void> hardDelete(String id) async {
        _live.removeWhere((c) => c.id == id);
        _removed.removeWhere((c) => c.id == id);
    }
}

class FakeTransactionsRepository implements TransactionsRepository {
    final List<TxOperation> operations = [];

    @override
    Future<List<TxOperation>> getAllLive() async => List.of(operations);

    @override
    Future<TxOperation?> getById(String id) async {
        for (final operation in operations) {
            if (operation.id == id) return operation;
        }
        return null;
    }

    @override
    Future<int?> getLastAccrualDateMs() async {
        int? best;
        for (final operation in operations) {
            final day = operation.accrualDateMs;
            if (operation.type == OperationType.accrual &&
                day != null &&
                (best == null || day > best)) {
                best = day;
            }
        }
        return best;
    }

    @override
    Future<bool> hasAccrualForDay(DateTime localDay) async {
        final dayMs = localMidnightMs(localDay);
        return operations.any((operation) =>
            operation.type == OperationType.accrual &&
            operation.accrualDateMs == dayMs);
    }

    @override
    Future<bool> hasAnyForAccount(String accountId) async => operations.any(
        (operation) =>
            operation.accountId == accountId ||
            operation.accountToId == accountId,
    );

    @override
    Future<bool> hasAnyForCategory(String categoryId) async => operations
        .any((operation) => operation.categoryId == categoryId);

    @override
    Future<void> deleteAllAccruals() async => operations
        .removeWhere((operation) => operation.type == OperationType.accrual);

    @override
    Future<void> add(TxOperation operation) async => operations.add(operation);

    @override
    Future<void> update(TxOperation operation) async {
        final index = operations.indexWhere((o) => o.id == operation.id);
        if (index != -1) operations[index] = operation;
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) async =>
        operations.removeWhere((o) => o.id == id);
}

class FakeDailyRateRepository implements DailyRateRepository {
    FakeDailyRateRepository([List<DailyRateRecord>? seed])
        : records = seed == null ? <DailyRateRecord>[] : List.of(seed);

    final List<DailyRateRecord> records;

    @override
    Future<DailyRateRecord?> getEffectiveAt(DateTime day) async {
        final dayMs = localMidnightMs(day);
        DailyRateRecord? best;
        for (final record in records) {
            if (record.effectiveFromMs <= dayMs &&
                (best == null || record.effectiveFromMs > best.effectiveFromMs)) {
                best = record;
            }
        }
        return best;
    }

    @override
    Future<List<DailyRateRecord>> getHistory() async => List.of(records);

    @override
    Future<void> addRate({
        required int rateMinor,
        required DateTime effectiveFrom,
    }) async {
        records.add(DailyRateRecord(
            id: _uuid.v4(),
            rateMinor: rateMinor,
            effectiveFromMs: localMidnightMs(effectiveFrom),
        ));
    }
}

class FakeSettingsRepository implements SettingsRepository {
    int negativeThresholdMinor = 0;
    bool notificationsEnabled = true;
    DateTime? lastNegativeAlertDay;
    DateTime? accrualStartDate;
    AppThemeMode themeMode = AppThemeMode.dark;

    @override
    Future<int> getNegativeThresholdMinor() async => negativeThresholdMinor;

    @override
    Future<void> setNegativeThresholdMinor(int valueMinor) async =>
        negativeThresholdMinor = valueMinor;

    @override
    Future<bool> getNotificationsEnabled() async => notificationsEnabled;

    @override
    Future<void> setNotificationsEnabled(bool value) async =>
        notificationsEnabled = value;

    @override
    Future<DateTime?> getLastNegativeAlertDay() async => lastNegativeAlertDay;

    @override
    Future<void> setLastNegativeAlertDay(DateTime day) async =>
        lastNegativeAlertDay = localMidnight(day);

    @override
    Future<DateTime?> getAccrualStartDate() async => accrualStartDate;

    @override
    Future<void> setAccrualStartDate(DateTime date) async =>
        accrualStartDate = localMidnight(date);

    @override
    Future<AppThemeMode> getThemeMode() async => themeMode;

    @override
    Future<void> setThemeMode(AppThemeMode mode) async =>
        themeMode = mode;
}

/// Fake бэкап-репозитория: считает вызовы полного сброса.
class FakeBackupRepository implements BackupRepository {
    int resetCount = 0;

    @override
    Future<RestoreSummary> resetToSeed() async {
        resetCount++;
        return const RestoreSummary(
            schemaVersion: 1,
            accountCount: 3,
            categoryCount: 19,
            transactionCount: 0,
        );
    }

    @override
    Future<String> exportCsv() => throw UnimplementedError();

    @override
    Future<String> createBackup() => throw UnimplementedError();

    @override
    Future<RestoreSummary> restore(String filePath) =>
        throw UnimplementedError();

    @override
    Future<RestoreSummary> restoreFromContent(String content) =>
        throw UnimplementedError();
}

class FakeBalanceRepository implements BalanceRepository {
    FakeBalanceRepository(this.snapshotValue);

    BalanceSnapshot snapshotValue;

    @override
    Future<BalanceSnapshot> snapshot() async => snapshotValue;
}

/// Фейковый отправитель уведомлений: считает вызовы, умеет «падать».
class FakeThresholdAlertSender implements ThresholdAlertSender {
    FakeThresholdAlertSender();

    int calls = 0;
    final List<int> balances = [];
    bool fail = false;

    @override
    Future<void> sendBalanceAlert(int balanceMinor) async {
        if (fail) throw Exception('send failed');
        calls++;
        balances.add(balanceMinor);
    }
}
