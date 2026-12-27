import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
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
        : categories = seed == null ? <Category>[] : List.of(seed);

    final List<Category> categories;

    @override
    Future<List<Category>> getAllLive() async => List.of(categories);

    @override
    Future<List<Category>> getAllIncludingDeleted() async =>
        List.of(categories);

    @override
    Future<List<Category>> getByKind(CategoryKind kind) async =>
        categories.where((c) => c.kind == kind).toList();

    @override
    Future<Category?> getById(String id) async {
        for (final category in categories) {
            if (category.id == id) return category;
        }
        return null;
    }

    @override
    Future<void> add(Category category) async => categories.add(category);

    @override
    Future<void> update(Category category) async {
        final index = categories.indexWhere((c) => c.id == category.id);
        if (index != -1) categories[index] = category;
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) async =>
        categories.removeWhere((c) => c.id == id);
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

class FakeSettingsRepository implements SettingsRepository {    int negativeThresholdMinor = 0;
    bool notificationsEnabled = true;
    DateTime? lastNegativeAlertDay;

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
