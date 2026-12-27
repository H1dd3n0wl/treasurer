import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/run_daily_accruals.dart';

import 'fake_repositories.dart';

/// Тесты догоняющего начисления дневной нормы (PRD 5.1, SPEC 4.2).
void main() {
    Account mainAccount({required DateTime createdAt}) => Account(
        id: 'm',
        name: 'Основной',
        kind: AccountKind.main,
        icon: 'account_balance_wallet',
        color: 0xFF3FA98E,
        isArchived: false,
        sortOrder: 0,
        createdAtMs: createdAt.millisecondsSinceEpoch,
    );

    const bufferAccount = Account(
        id: 'b',
        name: 'Буфер',
        kind: AccountKind.buffer,
        icon: 'savings',
        color: 0xFF7E57C2,
        isArchived: false,
        sortOrder: 1,
        createdAtMs: 0,
    );

    DailyRateRecord rate({required int minor, required DateTime from}) =>
        DailyRateRecord(
            id: 'rate-${from.millisecondsSinceEpoch}-$minor',
            rateMinor: minor,
            effectiveFromMs: localMidnightMs(from),
        );

    RunDailyAccruals buildUsecase(
        FakeAccountsRepository accounts,
        FakeTransactionsRepository tx,
        FakeDailyRateRepository rates,
    ) =>
        RunDailyAccruals(
            accountsRepository: accounts,
            transactionsRepository: tx,
            dailyRateRepository: rates,
        );

    test('первый запуск в день установки: начисление за сегодня', () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 10, 9, 0)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository([
            rate(minor: 70000, from: DateTime(2026, 12, 10)),
        ]);
        final usecase = buildUsecase(accounts, tx, rates);

        final summary = await usecase(now: DateTime(2026, 12, 10, 21, 0));

        expect(summary.createdCount, 1);
        expect(summary.totalAmountMinor, 70000);
        final accrual = tx.operations.single;
        expect(accrual.type, OperationType.accrual);
        expect(accrual.accountId, 'm');
        expect(accrual.accrualDateMs, localMidnightMs(DateTime(2026, 12, 10)));
        expect(accrual.dateMs, accrual.accrualDateMs);
    });

    test('повторный запуск идемпотентен', () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository([
            rate(minor: 70000, from: DateTime(2026, 12, 1)),
        ]);
        final usecase = buildUsecase(accounts, tx, rates);
        final now = DateTime(2026, 12, 3);

        await usecase(now: now);
        final summary2 = await usecase(now: now);

        expect(summary2.createdCount, 0);
        expect(summary2.totalAmountMinor, 0);
        expect(tx.operations, hasLength(3));
    });

    test('догоняет пропущенные дни, норма каждого дня своя', () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository([
            rate(minor: 50000, from: DateTime(2026, 12, 1)),
            rate(minor: 70000, from: DateTime(2026, 12, 5)),
        ]);
        final usecase = buildUsecase(accounts, tx, rates);

        final summary = await usecase(now: DateTime(2026, 12, 7));

        // 4 дня по 500 + 3 дня по 700.
        expect(summary.createdCount, 7);
        expect(summary.totalAmountMinor, 4 * 50000 + 3 * 70000);

        int amountForDay(int day) => tx.operations
            .firstWhere((o) => o.accrualDateMs == localMidnightMs(DateTime(2026, 12, day)))
            .amountMinor;
        expect(amountForDay(4), 50000);
        expect(amountForDay(5), 70000); // день смены нормы — уже новая
        expect(amountForDay(7), 70000);
    });

    test('дни до появления нормы пропускаются, задним числом не доначисляются',
        () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository([
            rate(minor: 70000, from: DateTime(2026, 12, 8)),
        ]);
        final usecase = buildUsecase(accounts, tx, rates);

        final summary = await usecase(now: DateTime(2026, 12, 10));

        // Только 8, 9 и 10 декабря.
        expect(summary.createdCount, 3);
        expect(summary.totalAmountMinor, 210000);
        final days = tx.operations
            .map((o) => DateTime.fromMillisecondsSinceEpoch(o.accrualDateMs!).day)
            .toList();
        expect(days, [8, 9, 10]);
    });

    test('без нормы начислений нет', () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository();
        final usecase = buildUsecase(accounts, tx, rates);

        final summary = await usecase(now: DateTime(2026, 12, 5));

        expect(summary.createdCount, 0);
        expect(tx.operations, isEmpty);
    });

    test('норма 0 трактуется как отсутствие нормы', () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository([
            rate(minor: 0, from: DateTime(2026, 12, 1)),
        ]);
        final usecase = buildUsecase(accounts, tx, rates);

        final summary = await usecase(now: DateTime(2026, 12, 3));

        expect(summary.createdCount, 0);
        expect(tx.operations, isEmpty);
    });

    test('продолжает со дня после последнего начисления', () async {
        final accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        final tx = FakeTransactionsRepository();
        final rates = FakeDailyRateRepository([
            rate(minor: 70000, from: DateTime(2026, 12, 1)),
        ]);
        // Уже есть начисление за 4 декабря.
        tx.operations.add(TxOperation(
            id: 'acc-4',
            type: OperationType.accrual,
            amountMinor: 70000,
            accountId: 'm',
            dateMs: localMidnightMs(DateTime(2026, 12, 4)),
            accrualDateMs: localMidnightMs(DateTime(2026, 12, 4)),
        ));
        final usecase = buildUsecase(accounts, tx, rates);

        final summary = await usecase(now: DateTime(2026, 12, 5));

        expect(summary.createdCount, 1);
        expect(tx.operations.last.accrualDateMs,
            localMidnightMs(DateTime(2026, 12, 5)));
    });
}
