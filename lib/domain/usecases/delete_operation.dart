import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:treasurer/domain/rules/ledger_integrity.dart';

/// Мягкое удаление операции (PRD 6.1). Начисления удалять нельзя —
/// корректируется сама норма.
///
/// Удаление блокируется, если без операции какое-то не-основное сальдо
/// уйдёт в минус (решение владельца от 29.12): нельзя удалять операции,
/// от которых зависят последующие — например, доход, на который уже
/// сделан перевод с того же счёта. Сначала удаляются зависимые
/// операции.
class DeleteOperation {
    DeleteOperation({
        required TransactionsRepository transactionsRepository,
        required AccountsRepository accountsRepository,
    })  : _transactions = transactionsRepository,
          _accounts = accountsRepository;

    final TransactionsRepository _transactions;
    final AccountsRepository _accounts;

    Future<void> call(String id, {DateTime? at}) async {
        final existing = await _transactions.getById(id);
        if (existing == null) {
            throw const DomainException('Операция не найдена');
        }
        if (existing.type == OperationType.accrual) {
            throw const DomainException('Начисления нельзя удалять');
        }

        // Журнал без удаляемой операции: итоговые сальдо всех
        // не-основных счетов должны остаться неотрицательными.
        final operations = await _transactions.getAllLive();
        final without = operations.where((op) => op.id != id).toList();
        ensureLedgerIntegrity(
            violations: ledgerBalanceViolations(
                accounts: await _accounts.getAllLive(),
                operations: without,
            ),
            action: 'удалить',
        );

        await _transactions.softDelete(id, at: at ?? DateTime.now());
    }
}
