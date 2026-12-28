import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/run_daily_accruals.dart';

import 'fake_repositories.dart';

/// Тесты догоняющего начисления дневной нормы (PRD 5.1, SPEC 4.2,
/// обновлено решением владельца от 28.12: группировка по периодам,
/// настраиваемая дата начала).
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

    late FakeAccountsRepository accounts;
    late FakeTransactionsRepository tx;
    late FakeDailyRateRepository rates;
    late FakeSettingsRepository settings;
    late RunDailyAccruals usecase;

    setUp(() {
        accounts = FakeAccountsRepository(
            main: mainAccount(createdAt: DateTime(2026, 12, 1)),
            buffer: bufferAccount,
        );
        tx = FakeTransactionsRepository();
        rates = FakeDailyRateRepository();
        settings = FakeSettingsRepository();
        usecase = RunDailyAccruals(
            accountsRepository: accounts,
            transactionsRepository: tx,
            dailyRateRepository: rates,
            settingsRepository: settings,
        );
    });

    test('одинаковая норма весь период — ОДНА сгруппированная запись',
        () async {
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        final summary =
            await usecase(now: DateTime(2026, 12, 10, 21, 0));

        // 10 дней × 700 = 7000 — одна запись, а не десять.
        expect(summary.createdCount, 1);
        expect(summary.totalAmountMinor, 700000);
        final accrual = tx.operations.single;
        expect(accrual.type, OperationType.accrual);
        expect(accrual.accrualDateMs, localMidnightMs(DateTime(2026, 12, 1)));
        // date — ПОСЛЕДНИЙ день периода (для графика баланса).
        expect(accrual.dateMs, localMidnightMs(DateTime(2026, 12, 10)));
        expect(accrual.note, 'Норма за 10 дн.');
    });

    test('повторный запуск идемпотентен — состояние не меняется', () async {
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        await usecase(now: DateTime(2026, 12, 3));
        final summary2 = await usecase(now: DateTime(2026, 12, 3));

        // Регенерация пересоздаёт группу, но состояние идентично.
        expect(summary2.createdCount, 1);
        expect(summary2.totalAmountMinor, 70000 * 3);
        expect(tx.operations, hasLength(1));
        expect(tx.operations.single.amountMinor, 70000 * 3);
    });

    test('смена нормы внутри месяца — одна запись с суммой за все дни',
        () async {
        rates.records.addAll([
            rate(minor: 50000, from: DateTime(2026, 12, 1)),
            rate(minor: 70000, from: DateTime(2026, 12, 5)),
        ]);

        final summary = await usecase(now: DateTime(2026, 12, 7));

        // Декабрь — один период: 1–4 по 500 (2000) + 5–7 по 700 (2100).
        expect(summary.createdCount, 1);
        expect(summary.totalAmountMinor, 200000 + 210000);
        final accrual = tx.operations.single;
        expect(accrual.amountMinor, 410000);
        expect(accrual.accrualDateMs, localMidnightMs(DateTime(2026, 12, 1)));
        expect(accrual.dateMs, localMidnightMs(DateTime(2026, 12, 7)));
        expect(accrual.note, 'Норма за 7 дн.');
    });

    test('период через границу месяца — записи на каждый месяц', () async {
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        final summary = await usecase(now: DateTime(2027, 1, 3));

        // Декабрь (1–31) и январь (1–3) — две записи.
        expect(summary.createdCount, 2);
        expect(summary.totalAmountMinor, 70000 * 34);
        final december = tx.operations[0];
        final january = tx.operations[1];
        expect(december.accrualDateMs, localMidnightMs(DateTime(2026, 12, 1)));
        expect(december.dateMs, localMidnightMs(DateTime(2026, 12, 31)));
        expect(december.amountMinor, 70000 * 31);
        expect(january.accrualDateMs, localMidnightMs(DateTime(2027, 1, 1)));
        expect(january.dateMs, localMidnightMs(DateTime(2027, 1, 3)));
        expect(january.amountMinor, 70000 * 3);
    });

    test('последний месяц обрезается по сегодня', () async {
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        final summary = await usecase(now: DateTime(2026, 12, 10, 23, 30));

        // Декабрь частично: 1–10 декабря (вечернее время не влияет).
        expect(summary.createdCount, 1);
        expect(tx.operations.single.amountMinor, 70000 * 10);
        expect(tx.operations.single.dateMs,
            localMidnightMs(DateTime(2026, 12, 10)));
    });

    test('дата начала в середине месяца — период обрезается с начала',
        () async {
        settings.setAccrualStartDate(DateTime(2026, 12, 20));
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        await usecase(now: DateTime(2027, 1, 5));

        // Два периода: 20–31 декабря и 1–5 января.
        expect(tx.operations[0].accrualDateMs,
            localMidnightMs(DateTime(2026, 12, 20)));
        expect(tx.operations[0].amountMinor, 70000 * 12);
        expect(tx.operations[1].amountMinor, 70000 * 5);
    });

    test('ретроактивно: дни до первой нормы считаются по первой норме '
        '(решение владельца от 28.12)', () async {
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 5)));

        final summary = await usecase(now: DateTime(2026, 12, 10));

        // Владелец ждёт «плюсы с даты начала до сегодня»: 1–10 декабря
        // по 700 — одна группа.
        expect(summary.createdCount, 1);
        expect(summary.totalAmountMinor, 70000 * 10);
        expect(tx.operations.single.accrualDateMs,
            localMidnightMs(DateTime(2026, 12, 1)));
    });

    test('дни без нормы в начале месяца заполняются ретроактивно',
        () async {
        rates.records.addAll([
            rate(minor: 50000, from: DateTime(2026, 12, 1)),
            rate(minor: 70000, from: DateTime(2026, 12, 5)),
        ]);

        final summary = await usecase(now: DateTime(2026, 12, 10));

        // Ретро-правило: 1–10 декабря по действующим нормам,
        // один месячный период: 4 × 500 + 6 × 700.
        expect(summary.createdCount, 1);
        expect(summary.totalAmountMinor, 4 * 50000 + 6 * 70000);
    });

    test('без нормы начислений нет', () async {
        final summary = await usecase(now: DateTime(2026, 12, 5));
        expect(summary.createdCount, 0);
        expect(tx.operations, isEmpty);
    });

    test('норма 0 трактуется как отсутствие нормы', () async {
        rates.records.add(rate(minor: 0, from: DateTime(2026, 12, 1)));
        final summary = await usecase(now: DateTime(2026, 12, 3));
        expect(summary.createdCount, 0);
    });

    test('настраиваемая дата начала начислений (решение владельца)',
        () async {
        settings.setAccrualStartDate(DateTime(2026, 12, 5));
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        final summary = await usecase(now: DateTime(2026, 12, 10));

        // Начисления только с 5 декабря, до 4-го — из «до начала».
        expect(summary.createdCount, 1);
        expect(
            tx.operations.single.accrualDateMs,
            localMidnightMs(DateTime(2026, 12, 5)),
        );
        expect(summary.totalAmountMinor, 70000 * 6);
    });

    test('смена даты начала: регенерация пересчитывает историю', () async {
        settings.setAccrualStartDate(DateTime(2026, 12, 3));
        rates.records.add(rate(minor: 70000, from: DateTime(2026, 12, 1)));

        await usecase(now: DateTime(2026, 12, 5));
        expect(tx.operations.single.accrualDateMs,
            localMidnightMs(DateTime(2026, 12, 3)));

        // Владелец передвинул начало на 1 декабря.
        settings.setAccrualStartDate(DateTime(2026, 12, 1));
        await usecase(now: DateTime(2026, 12, 5));

        expect(tx.operations, hasLength(1));
        expect(tx.operations.single.accrualDateMs,
            localMidnightMs(DateTime(2026, 12, 1)));
        expect(tx.operations.single.amountMinor, 70000 * 5);
    });
}
