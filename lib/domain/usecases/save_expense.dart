import 'package:uuid/uuid.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/categories_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:treasurer/domain/rules/sufficient_funds.dart';

/// Сохранение расхода (PRD 6.1, SPEC 3.4).
///
/// Правила: сумма > 0; дата не в будущем; счёт существует; категория
/// обязательна и должна быть расходной; сальдо не-основного счёта не может
/// уходить в минус (замечание владельца от 28.12). Любой расход уменьшает
/// локальный баланс — это делает формула баланса.
class SaveExpense {
    SaveExpense({
        required TransactionsRepository transactionsRepository,
        required CategoriesRepository categoriesRepository,
        required AccountsRepository accountsRepository,
    })  : _transactions = transactionsRepository,
          _categories = categoriesRepository,
          _accounts = accountsRepository;

    final TransactionsRepository _transactions;
    final CategoriesRepository _categories;
    final AccountsRepository _accounts;

    static const _uuid = Uuid();

    Future<void> call({
        required int amountMinor,
        required String accountId,
        required String categoryId,
        DateTime? date,
        String? note,
    }) async {
        if (amountMinor <= 0) {
            throw const DomainException('Сумма расхода должна быть больше нуля');
        }
        final effectiveDate = date ?? DateTime.now();
        if (isFutureLocalDate(effectiveDate)) {
            throw const DomainException('Дата не может быть в будущем');
        }
        final account = await _accounts.getById(accountId);
        if (account == null) {
            throw const DomainException('Счёт не найден');
        }
        if (!account.isLive) {
            throw const DomainException('Счёт удалён');
        }
        final category = await _categories.getById(categoryId);
        if (category == null || category.kind != CategoryKind.expense) {
            throw const DomainException('Нужна расходная категория');
        }
        await ensureSufficientFunds(
            accountsRepository: _accounts,
            transactionsRepository: _transactions,
            account: account,
            amountMinor: amountMinor,
        );
        await _transactions.add(TxOperation(
            id: _uuid.v4(),
            type: OperationType.expense,
            amountMinor: amountMinor,
            accountId: account.id,
            categoryId: category.id,
            dateMs: effectiveDate.millisecondsSinceEpoch,
            note: note,
        ));
    }
}
