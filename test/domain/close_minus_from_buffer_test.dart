import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';
import 'package:treasurer/domain/usecases/close_minus_from_buffer.dart';
import 'package:treasurer/domain/usecases/save_transfer.dart';

import 'fake_repositories.dart';

/// Тесты «закрыть минус из буфера» (PRD 5.4, SPEC 5).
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
    final date = DateTime(2026, 12, 10).millisecondsSinceEpoch;

    CloseMinusFromBuffer build(FakeTransactionsRepository transactions) {
        final accounts =
            FakeAccountsRepository(main: mainAccount, buffer: bufferAccount);
        final snapshot = BalanceCalculator.composeSnapshot(
            accounts: [mainAccount, bufferAccount],
            operations: transactions.operations,
        );
        return CloseMinusFromBuffer(
            balanceRepository: FakeBalanceRepository(snapshot),
            saveTransfer: SaveTransfer(
                transactionsRepository: transactions,
                accountsRepository: accounts,
            ),
        );
    }

    test('переводит весь остаток буфера на основной счёт', () async {
        final transactions = FakeTransactionsRepository()
          ..operations.add(
              TxOperation(
                  id: 'i1',
                  type: OperationType.income,
                  amountMinor: 50000,
                  accountId: 'b',
                  categoryId: 'c-salary',
                  dateMs: date,
              ),
          );

        final transferred = await build(transactions)();

        expect(transferred, 50000);
        final transfer = transactions.operations
            .singleWhere((op) => op.type == OperationType.transfer);
        expect(transfer.accountId, 'b');
        expect(transfer.accountToId, 'm');
        expect(transfer.amountMinor, 50000);
    });

    test('пустой буфер — перевода нет, возвращается 0', () async {
        final transactions = FakeTransactionsRepository();

        final transferred = await build(transactions)();

        expect(transferred, 0);
        expect(
            transactions.operations
                .where((op) => op.type == OperationType.transfer),
            isEmpty,
        );
    });
}
