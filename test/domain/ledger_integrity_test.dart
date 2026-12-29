import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/rules/ledger_integrity.dart';

/// Тесты правила целостности журнала (PRD 5.2, решение владельца
/// от 29.12): сальдо не-основных счетов не уходит в минус.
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
    const cardAccount = Account(
        id: 'r1',
        name: 'Карта',
        kind: AccountKind.regular,
        icon: 'i',
        color: 0xFF000000,
        isArchived: false,
        sortOrder: 2,
        createdAtMs: 0,
    );
    const cashAccount = Account(
        id: 'r2',
        name: 'Наличные',
        kind: AccountKind.regular,
        icon: 'i',
        color: 0xFF000000,
        isArchived: false,
        sortOrder: 3,
        createdAtMs: 0,
    );
    const accounts = [mainAccount, bufferAccount, cardAccount, cashAccount];

    TxOperation op(
        OperationType type,
        int amountMinor,
        String accountId, {
        String? to,
    }) => TxOperation(
        id: '$type-$accountId-$to-$amountMinor',
        type: type,
        amountMinor: amountMinor,
        accountId: accountId,
        accountToId: to,
        dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
    );

    test('баг-репорт владельца: удаление дохода опустошает счёт перевода', () {
        // Доход +100 на «Карту», затем перевод 100 «Карта» → «Наличные».
        final ledger = [
            op(OperationType.income, 10000, 'r1'),
            op(OperationType.transfer, 10000, 'r1', to: 'r2'),
        ];

        // С доходом — валидно.
        expect(
            ledgerBalanceViolations(accounts: accounts, operations: ledger),
            isEmpty,
        );

        // Без дохода «Карта» уходит в -100 — нарушение с именем счёта.
        final violations = ledgerBalanceViolations(
            accounts: accounts,
            operations: [ledger[1]],
        );
        expect(violations, hasLength(1));
        expect(violations.single.accountName, 'Карта');
        expect(violations.single.balanceMinor, -10000);
    });

    test('основной счёт может быть в минусе — нарушения нет', () {
        final ledger = [op(OperationType.expense, 50000, 'm')];
        expect(
            ledgerBalanceViolations(accounts: accounts, operations: ledger),
            isEmpty,
        );
    });

    test('нарушение по буферному счёту тоже ловится', () {
        final ledger = [op(OperationType.transfer, 30000, 'b', to: 'r1')];
        final violations = ledgerBalanceViolations(
            accounts: accounts,
            operations: ledger,
        );
        expect(violations, hasLength(1));
        expect(violations.single.accountName, 'Буфер');
    });

    test('несколько счетов в минусе — по нарушению на каждый', () {
        final ledger = [
            op(OperationType.transfer, 10000, 'r1', to: 'r2'),
            op(OperationType.transfer, 20000, 'b', to: 'r2'),
        ];
        final violations = ledgerBalanceViolations(
            accounts: accounts,
            operations: ledger,
        );
        expect(violations, hasLength(2));
        final names = violations.map((v) => v.accountName).toSet();
        expect(names, {'Карта', 'Буфер'});
    });
}
