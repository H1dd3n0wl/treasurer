import '../../core/errors/domain_exception.dart';
import '../../core/utils/dates.dart';
import '../entities/category.dart';
import '../entities/operation.dart';
import '../repositories/accounts_repository.dart';
import '../repositories/categories_repository.dart';
import '../repositories/transactions_repository.dart';
import '../rules/sufficient_funds.dart';
import '../rules/transfer_rules.dart';

/// Обновление существующей операции (PRD 6.1). Начисления изменять нельзя,
/// дата не может быть в будущем, сальдо не-основного счёта не уходит в
/// минус. Валидация — те же правила, что и при создании (SPEC 3.4).
class UpdateOperation {
    UpdateOperation({
        required TransactionsRepository transactionsRepository,
        required CategoriesRepository categoriesRepository,
        required AccountsRepository accountsRepository,
    })  : _transactions = transactionsRepository,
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

        switch (operation.type) {
            case OperationType.expense:
            case OperationType.income:
                final category =
                    await _categories.getById(operation.categoryId ?? '');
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

        await _transactions.update(operation);
    }
}

/// Мягкое удаление операции (PRD 6.1). Начисления удалять нельзя —
/// корректируется сама норма.
class DeleteOperation {
    DeleteOperation({required TransactionsRepository transactionsRepository})
        : _transactions = transactionsRepository;

    final TransactionsRepository _transactions;

    Future<void> call(String id, {DateTime? at}) async {
        final existing = await _transactions.getById(id);
        if (existing == null) {
            throw const DomainException('Операция не найдена');
        }
        if (existing.type == OperationType.accrual) {
            throw const DomainException('Начисления нельзя удалять');
        }
        await _transactions.softDelete(id, at: at ?? DateTime.now());
    }
}
