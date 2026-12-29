import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/categories_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:treasurer/domain/rules/ledger_integrity.dart';
import 'package:treasurer/domain/rules/sufficient_funds.dart';
import 'package:treasurer/domain/rules/transfer_rules.dart';

/// Обновление существующей операции (PRD 6.1). Начисления изменять нельзя,
/// дата не может быть в будущем, сальдо не-основного счёта не уходит в
/// минус. Валидация — те же правила, что и при создании (SPEC 3.4).
class UpdateOperation {
    UpdateOperation({
        required TransactionsRepository transactionsRepository,
        required CategoriesRepository categoriesRepository,
        required AccountsRepository accountsRepository,
    }) : _transactions = transactionsRepository,
              _categories = categoriesRepository,
              _accounts = accountsRepository;

    final TransactionsRepository _transactions;
    final CategoriesRepository _categories;
    final AccountsRepository _accounts;

    Future<void> call(TxOperation operation) async {
        if (operation.type == OperationType.accrual) {
            throw const DomainException('Начисления нельзя изменять');
        }
        if (operation.amountMinor <= 0) {
            throw const DomainException('Сумма должна быть больше нуля');
        }
        if (isFutureLocalDate(
            DateTime.fromMillisecondsSinceEpoch(operation.dateMs),
        )) {
            throw const DomainException('Дата не может быть в будущем');
        }
        final existing = await _transactions.getById(operation.id);
        if (existing == null) {
            throw const DomainException('Операция не найдена');
        }
        final account = await _accounts.getById(operation.accountId);
        if (account == null) {
            throw const DomainException('Счёт не найден');
        }
        if (!account.isLive) {
            throw const DomainException('Счёт удалён');
        }

        switch (operation.type) {
            case OperationType.expense:
            case OperationType.income:
                final category = await _categories.getById(operation.categoryId ?? '');
                final expectedKind = operation.type == OperationType.expense
                        ? CategoryKind.expense
                        : CategoryKind.income;
                if (category == null || category.kind != expectedKind) {
                    throw const DomainException(
                        'Категория не соответствует типу операции',
                    );
                }
            case OperationType.transfer:
                final to = await _accounts.getById(operation.accountToId ?? '');
                if (to == null) {
                    throw const DomainException('Счёт зачисления не найден');
                }
                if (!to.isLive) {
                    throw const DomainException('Счёт зачисления удалён');
                }
                if (!isTransferAllowed(
                    fromKind: account.kind,
                    toKind: to.kind,
                    fromId: account.id,
                    toId: to.id,
                )) {
                    throw const DomainException(
                        'Такой перевод запрещён (основной ↔ обычный счёт)',
                    );
                }
            case OperationType.accrual:
                throw const DomainException('Начисления нельзя изменять');
        }

        // Остаток: при редактировании исключаем эффект старой версии
        // операции и проверяем новую (замечание владельца от 28.12).
        if (operation.type == OperationType.expense ||
                operation.type == OperationType.transfer) {
            await ensureSufficientFunds(
                accountsRepository: _accounts,
                transactionsRepository: _transactions,
                account: account,
                amountMinor: operation.amountMinor,
                replacing: operation,
            );
        }

        // Целостность журнала после правки (решение владельца от 29.12):
        // правка дохода в меньшую сторону или смена счёта-получателя
        // перевода может опустошить другой счёт — проверяем итоговые
        // сальдо ВСЕХ не-основных счетов на журнале «без старой версии
        // + с новой».
        final liveOperations = await _transactions.getAllLive();
        final ledger = [
            ...liveOperations.where((op) => op.id != operation.id),
            operation,
        ];
        _ensureLedgerIntegrity(
            violations: ledgerBalanceViolations(
                accounts: await _accounts.getAllLive(),
                operations: ledger,
            ),
            action: 'изменить',
        );

        await _transactions.update(operation);
    }
}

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
    }) : _transactions = transactionsRepository,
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
        _ensureLedgerIntegrity(
            violations: ledgerBalanceViolations(
                accounts: await _accounts.getAllLive(),
                operations: without,
            ),
            action: 'удалить',
        );

        await _transactions.softDelete(id, at: at ?? DateTime.now());
    }
}

/// Бросает DomainException, если после изменения журнала какое-то
/// не-основное сальдо отрицательно. Сообщение называет счёт и итог
/// и подсказывает удалить/уменьшить зависимые операции.
void _ensureLedgerIntegrity({
    required List<LedgerViolation> violations,
    required String action,
}) {
    if (violations.isEmpty) return;
    final violation = violations.first;
    throw DomainException(
        'Нельзя $action операцию: счёт «${violation.accountName}» станет '
        '${formatMinor(violation.balanceMinor)}. Сначала удалите или '
        'уменьшите зависимые операции (переводы, расходы) с этого счёта.',
    );
}
