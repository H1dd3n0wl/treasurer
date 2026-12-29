import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';
import 'package:treasurer/presentation/providers/repositories_providers.dart';

import '../domain/fake_repositories.dart';

/// Общий харнесс для виджет-тестов приложения.
///
/// Заменяет ВСЕ провайдеры репозиториев на fake-версии: IndexedStack
/// строит все вкладки сразу, поэтому дашборд загружается даже когда
/// тестируется другой экран — без override'ов он потянет реальную БД.
///
/// Все даты относительные к «сегодня», чтобы тесты не зависели от календаря.
/// Тип Override не экспортируется из Riverpod 3 публично, поэтому харнесс
/// отдаёт метод wrap(), оборачивающий виджет в настроенный ProviderScope.
class TestHarness {
    TestHarness._(
        this._wrap, {
        required this.accounts,
        required this.transactions,
        required this.categories,
        required this.settings,
        required this.backup,
    });

    final Widget Function(Widget child) _wrap;

    /// Оборачивает child в ProviderScope с fake-репозиториями.
    Widget wrap(Widget child) => _wrap(child);

    final FakeAccountsRepository accounts;
    final FakeTransactionsRepository transactions;
    final FakeCategoriesRepository categories;
    final FakeSettingsRepository settings;

    /// Для тестов полного сброса и экспорта/бэкапа.
    final FakeBackupRepository backup;
}

const List<Category> _testCategories = [
    Category(
        id: 'c-food',
        name: 'Продукты',
        kind: CategoryKind.expense,
        icon: 'i',
        color: 0xFF66BB6A,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 0,
    ),
    Category(
        id: 'c-cafe',
        name: 'Кафе',
        kind: CategoryKind.expense,
        icon: 'i',
        color: 0xFFFFA726,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 1,
    ),
    Category(
        id: 'c-salary',
        name: 'Зарплата',
        kind: CategoryKind.income,
        icon: 'i',
        color: 0xFF66BB6A,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 0,
    ),
];

TestHarness buildTestHarness({
    List<TxOperation> operations = const [],
    int? rateMinor,
    int snapshotLocalMinor = 0,
    int thresholdMinor = 0,
}) {
    final today = DateTime.now();

    final mainAccount = Account(
        id: 'm',
        name: 'Основной',
        kind: AccountKind.main,
        icon: 'account_balance_wallet',
        color: 0xFF3FA98E,
        isArchived: false,
        sortOrder: 0,
        // Счёт создан 1-го числа текущего месяца — точка старта начислений.
        createdAtMs: localMidnightMs(DateTime(today.year, today.month, 1)),
    );
    const bufferAccount = Account(
        id: 'b',
        name: 'Буфер',
        kind: AccountKind.buffer,
        icon: 'savings',
        color: 0xFF7E57C2,
        initialBalanceMinor: 50000,
        isArchived: false,
        sortOrder: 1,
        createdAtMs: 0,
    );
    const cardAccount = Account(
        id: 'r1',
        name: 'Карта',
        kind: AccountKind.regular,
        icon: 'payments',
        color: 0xFF90A4AE,
        initialBalanceMinor: 50000,
        isArchived: false,
        sortOrder: 2,
        createdAtMs: 0,
    );
    const cashAccount = Account(
        id: 'r2',
        name: 'Наличные',
        kind: AccountKind.regular,
        icon: 'payments',
        color: 0xFF90A4AE,
        isArchived: false,
        sortOrder: 3,
        createdAtMs: 0,
    );

    final accounts = FakeAccountsRepository(
        main: mainAccount,
        buffer: bufferAccount,
        others: [cardAccount, cashAccount],
    );
    final transactions = FakeTransactionsRepository()
      ..operations.addAll(operations);
    final rates = rateMinor == null
        ? FakeDailyRateRepository()
        : FakeDailyRateRepository([
            DailyRateRecord(
                id: 'rate-1',
                rateMinor: rateMinor,
                // Норма действует с 1-го числа текущего месяца.
                effectiveFromMs:
                    localMidnightMs(DateTime(today.year, today.month, 1)),
            ),
        ]);
    final settings = FakeSettingsRepository()
      ..negativeThresholdMinor = thresholdMinor;

    // Фиксированный срез для BalanceRepository: локальный баланс задаётся
    // synthetic-операцией, независимой от реального календаря.
    final snapshotOperations = <TxOperation>[
        if (snapshotLocalMinor > 0)
            TxOperation(
                id: 'snapshot-income',
                type: OperationType.income,
                amountMinor: snapshotLocalMinor,
                accountId: 'm',
                categoryId: 'c-salary',
                dateMs: today.millisecondsSinceEpoch,
            ),
    ];
    final snapshot = BalanceCalculator.composeSnapshot(
        accounts: [mainAccount, bufferAccount, cardAccount, cashAccount],
        operations: snapshotOperations,
    );

    final backup = FakeBackupRepository();

    return TestHarness._(
        (child) => ProviderScope(
            overrides: [
                accountsRepositoryProvider.overrideWithValue(accounts),
                categoriesRepositoryProvider.overrideWithValue(
                    FakeCategoriesRepository(_testCategories),
                ),
                transactionsRepositoryProvider.overrideWithValue(transactions),
                dailyRateRepositoryProvider.overrideWithValue(rates),
                settingsRepositoryProvider.overrideWithValue(settings),
                balanceRepositoryProvider.overrideWithValue(
                    FakeBalanceRepository(snapshot),
                ),
                backupRepositoryProvider.overrideWithValue(backup),
            ],
            child: child,
        ),
        accounts: accounts,
        transactions: transactions,
        categories: FakeCategoriesRepository(_testCategories),
        settings: settings,
        backup: backup,
    );
}

/// Расход «сегодня» — детерминированная операция для тестов дашборда.
TxOperation todayExpense({
    required int amountMinor,
    String id = 'e1',
    String accountId = 'm',
}) =>
    TxOperation(
        id: id,
        type: OperationType.expense,
        amountMinor: amountMinor,
        accountId: accountId,
        categoryId: 'c-food',
        dateMs: DateTime.now().millisecondsSinceEpoch,
    );
