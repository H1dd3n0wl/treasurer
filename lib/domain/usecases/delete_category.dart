import 'package:treasurer/domain/repositories/categories_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

/// Удаление категории (PRD 6.3): если по ней нет ни одной операции
/// (включая мягко удалённые) — физическое удаление строки; если есть —
/// мягкое (имя и цвет остаются в старых операциях).
class DeleteCategory {
    DeleteCategory({
        required CategoriesRepository categoriesRepository,
        required TransactionsRepository transactionsRepository,
    })  : _categories = categoriesRepository,
          _transactions = transactionsRepository;

    final CategoriesRepository _categories;
    final TransactionsRepository _transactions;

    Future<void> call(String id) async {
        final hasOperations = await _transactions.hasAnyForCategory(id);
        if (hasOperations) {
            await _categories.softDelete(id, at: DateTime.now());
        } else {
            await _categories.hardDelete(id);
        }
    }
}
