import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

/// Тесты расчёта локального баланса по дням для графика (PRD 7.4).
void main() {
    const kinds = {
        'm': AccountKind.main,
        'b': AccountKind.buffer,
        'r1': AccountKind.regular,
    };

    TxOperation op(
        OperationType type,
        int amountMinor,
        String accountId, {
        String? to,
        required DateTime date,
    }) =>
        TxOperation(
            id: '$type-$accountId-$to-${date.millisecondsSinceEpoch}',
            type: type,
            amountMinor: amountMinor,
            accountId: accountId,
            accountToId: to,
            dateMs: date.millisecondsSinceEpoch,
        );

    test('баланс по дням учитывает операции до начала окна как базу', () {
        final today = DateTime(2026, 12, 10);
        final operations = [
            // Задолго до окна — попадает в «базу» первого дня.
            op(OperationType.expense, 20000, 'r1',
                date: DateTime(2026, 12, 1)),
            // Накануне окна.
            op(OperationType.expense, 10000, 'r1',
                date: DateTime(2026, 12, 7, 18)),
            op(OperationType.income, 50000, 'm', date: DateTime(2026, 12, 9)),
            op(OperationType.accrual, 70000, 'm', date: DateTime(2026, 12, 10)),
            op(OperationType.expense, 30000, 'b', date: DateTime(2026, 12, 10)),
        ];

        final result = BalanceCalculator.localBalanceByDay(
            accountKinds: kinds,
            operations: operations,
            today: today,
            days: 3,
        );

        // 08.12: база −200 −100 = −300
        expect(result[0], -30000);
        // 09.12: +500 доход в основной
        expect(result[1], 20000);
        // 10.12: +700 начисление, −300 расход
        expect(result[2], 60000);
        expect(result, hasLength(3));
    });

    test('пустой журнал — нули за все дни', () {
        final result = BalanceCalculator.localBalanceByDay(
            accountKinds: kinds,
            operations: const [],
            today: DateTime(2026, 12, 10),
            days: 5,
        );
        expect(result, List.filled(5, 0));
    });

    test('переводы буфер↔основной влияют на график, обычные — нет', () {
        final today = DateTime(2026, 12, 10);
        final result = BalanceCalculator.localBalanceByDay(
            accountKinds: kinds,
            operations: [
                op(OperationType.transfer, 15000, 'b', to: 'm',
                    date: DateTime(2026, 12, 10, 10)),
                op(OperationType.transfer, 7000, 'r1', to: 'm',
                    date: DateTime(2026, 12, 10, 11)),
            ],
            today: today,
            days: 1,
        );
        expect(result, [15000]);
    });

    test('границы дней: операция ровно в полночь дня учитывается в этот день',
        () {
        final today = DateTime(2026, 12, 10);
        final result = BalanceCalculator.localBalanceByDay(
            accountKinds: kinds,
            operations: [
                op(OperationType.accrual, 70000, 'm',
                    date: localMidnight(DateTime(2026, 12, 9))),
            ],
            today: today,
            days: 2,
        );
        // 09.12 уже содержит начисление за 9-е.
        expect(result, [70000, 70000]);
    });
}
