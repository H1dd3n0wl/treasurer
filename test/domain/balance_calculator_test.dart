import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

/// Тесты чистых формул балансов (PRD 5.6, SPEC 4.1).
void main() {
    const mainAccount = Account(
        id: 'm',
        name: 'Основной',
        kind: AccountKind.main,
        icon: 'i',
        color: 0xFF000000,
        isArchived: false,
        sortOrder: 0,
        createdAtMs: 0,
    );
    const bufferAccount = Account(
        id: 'b',
        name: 'Буфер',
        kind: AccountKind.buffer,
        icon: 'i',
        color: 0xFF000000,
        isArchived: false,
        sortOrder: 1,
        createdAtMs: 0,
    );
    // Обычный счёт с начальным балансом 1000,00 (100000 копеек).
    const regularWithStart = Account(
        id: 'r1',
        name: 'Карта',
        kind: AccountKind.regular,
        icon: 'i',
        color: 0xFF000000,
        initialBalanceMinor: 100000,
        isArchived: false,
        sortOrder: 2,
        createdAtMs: 0,
    );
    const regularPlain = Account(
        id: 'r2',
        name: 'Наличные',
        kind: AccountKind.regular,
        icon: 'i',
        color: 0xFF000000,
        isArchived: false,
        sortOrder: 3,
        createdAtMs: 0,
    );

    const accounts = [mainAccount, bufferAccount, regularWithStart, regularPlain];
    const kinds = {
        'm': AccountKind.main,
        'b': AccountKind.buffer,
        'r1': AccountKind.regular,
        'r2': AccountKind.regular,
    };

    TxOperation op(
        OperationType type,
        int amountMinor,
        String accountId, {
        String? to,
        int? amountTo,
    }) =>
        TxOperation(
            id: '$type-$accountId-$to-$amountMinor',
            type: type,
            amountMinor: amountMinor,
            accountId: accountId,
            accountToId: to,
            amountToMinor: amountTo,
            dateMs: 0,
        );

    group('локальный баланс', () {
        test('пустой журнал — ноль', () async {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: const [],
            );
            expect(result, 0);
        });

        test('начисления складываются', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [op(OperationType.accrual, 70000, 'm')],
            );
            expect(result, 70000);
        });

        test('любой расход уменьшает, с какого бы счёта ни шёл', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [op(OperationType.expense, 30000, 'r1')],
            );
            expect(result, -30000);
        });

        test('доход в основной увеличивает, в буфер — нет', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [
                    op(OperationType.income, 100000, 'm'),
                    op(OperationType.income, 50000, 'b'),
                ],
            );
            expect(result, 100000);
        });

        test('перевод буфер→основной увеличивает', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [op(OperationType.transfer, 20000, 'b', to: 'm')],
            );
            expect(result, 20000);
        });

        test('перевод основной→буфер не влияет на локальный баланс '
            '(переводы из основного запрещены — PRD 5.4)', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [op(OperationType.transfer, 20000, 'm', to: 'b')],
            );
            expect(result, 0);
        });

        test('переводы между обычными счетами не влияют', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [
                    op(OperationType.transfer, 15000, 'r1', to: 'r2'),
                    op(OperationType.transfer, 5000, 'b', to: 'r2'),
                ],
            );
            expect(result, 0);
        });

        test('комбинация операций даёт итог по формуле', () {
            final result = BalanceCalculator.localBalance(
                accountKinds: kinds,
                operations: [
                    op(OperationType.accrual, 70000, 'm'),
                    op(OperationType.accrual, 70000, 'm'),
                    op(OperationType.expense, 50000, 'r1'),
                    op(OperationType.expense, 20000, 'r2'),
                    op(OperationType.income, 100000, 'm'),
                    op(OperationType.transfer, 30000, 'b', to: 'm'),
                ],
            );
            // 140000 − 70000 + 100000 + 30000 = 200000
            expect(result, 200000);
        });
    });

    group('балансы счетов', () {
        test('учитывается initialBalance обычного счёта', () {
            final balances = BalanceCalculator.allAccountBalances(
                accounts: accounts,
                operations: const [],
            );
            expect(balances['r1'], 100000);
            expect(balances['m'], 0);
        });

        test('расход списывает только со своего счёта', () {
            final balances = BalanceCalculator.allAccountBalances(
                accounts: accounts,
                operations: [op(OperationType.expense, 30000, 'r1')],
            );
            expect(balances['r1'], 70000);
            expect(balances['r2'], 0);
            expect(balances['m'], 0);
        });

        test('перевод между обычными счетами с разной суммой amountTo', () {
            final balances = BalanceCalculator.allAccountBalances(
                accounts: accounts,
                operations: [
                    op(OperationType.transfer, 10000, 'r1', to: 'r2', amountTo: 12000),
                ],
            );
            expect(balances['r1'], 90000);
            expect(balances['r2'], 12000);
        });

        test('перевод буфер→основной двигает оба баланса', () {
            final balances = BalanceCalculator.allAccountBalances(
                accounts: accounts,
                operations: [op(OperationType.transfer, 20000, 'b', to: 'm')],
            );
            expect(balances['b'], -20000);
            expect(balances['m'], 20000);
        });
    });

    group('composeSnapshot', () {
        test('возвращает полный срез', () {
            final snapshot = BalanceCalculator.composeSnapshot(
                accounts: accounts,
                operations: [
                    op(OperationType.accrual, 70000, 'm'),
                    op(OperationType.expense, 20000, 'r2'),
                ],
            );
            expect(snapshot, isA<BalanceSnapshot>());
            expect(snapshot.mainAccountId, 'm');
            expect(snapshot.bufferAccountId, 'b');
            expect(snapshot.localBalanceMinor, 50000);
            expect(snapshot.balanceOf('r2'), -20000);
            expect(snapshot.balanceOf('unknown'), 0);
        });

        test('бросает DomainException без основного/буферного счёта', () {
            expect(
                () => BalanceCalculator.composeSnapshot(
                    accounts: const [regularPlain],
                    operations: const [],
                ),
                throwsA(isA<DomainException>()),
            );
        });
    });
}
