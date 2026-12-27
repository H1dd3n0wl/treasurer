import 'package:uuid/uuid.dart';

import '../../core/errors/domain_exception.dart';
import '../../core/utils/dates.dart';
import '../entities/category.dart';
import '../entities/operation.dart';
import '../repositories/accounts_repository.dart';
import '../repositories/categories_repository.dart';
import '../repositories/transactions_repository.dart';

/// Сохранение дохода (PRD 5.3, 6.1). Дата не может быть в будущем.
///
/// Счёт-получатель определяет влияние на локальный баланс: «Основной» —
/// увеличивает, «Буфер» — откладывает в плюс, обычный счёт — только его
/// баланс. Само влияние считается формулой баланса.
class SaveIncome {
    SaveIncome({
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
            throw const DomainException('Сумма дохода должна быть больше нуля');
        }
        final effectiveDate = date ?? DateTime.now();
        if (isFutureLocalDate(effectiveDate)) {
            throw const DomainException('Дата не может быть в будущем');
        }
        final account = await _accounts.getById(accountId);
        if (account == null) {
            throw const DomainException('Счёт не найден');
        }
        final category = await _categories.getById(categoryId);
        if (category == null || category.kind != CategoryKind.income) {
            throw const DomainException('Нужна доходная категория');
        }
        await _transactions.add(TxOperation(
            id: _uuid.v4(),
            type: OperationType.income,
            amountMinor: amountMinor,
            accountId: account.id,
            categoryId: category.id,
            dateMs: effectiveDate.millisecondsSinceEpoch,
            note: note,
        ));
    }
}
