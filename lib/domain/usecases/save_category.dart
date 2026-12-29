import 'package:uuid/uuid.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/repositories/categories_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

/// Сохранение категории: создание с проверкой уникальности имени,
/// «воскрешение» удалённой категории с тем же именем и правка
/// (PRD 6.3, решение владельца от 28.12).
///
/// Правила:
/// - живая категория с таким же именем и типом уже есть → ошибка;
/// - мягко удалённая с таким же именем и типом → ВОСКРЕШЕНИЕ: снимаем
///   удаление и применяем выбранный цвет (новая строка не создаётся);
/// - удаление своей категории — через [DeleteCategory].
class SaveCategory {
    SaveCategory({required CategoriesRepository categoriesRepository})
        : _categories = categoriesRepository;

    final CategoriesRepository _categories;

    static const _uuid = Uuid();

    Future<void> call({
        required String name,
        required CategoryKind kind,
        required int color,
        String? existingId,
        bool? hidden,
    }) async {
        final trimmed = name.trim();
        if (trimmed.isEmpty) {
            throw const DomainException('Введите название');
        }

        // Уникальность имени внутри типа (без учёта регистра).
        final all = await _categories.getAllIncludingDeleted();
        Category? deletedMatch;
        for (final category in all) {
            if (category.kind != kind) continue;
            final sameName =
                category.name.trim().toLowerCase() == trimmed.toLowerCase();
            if (!sameName) continue;
            if (existingId != null && category.id == existingId) continue;
            if (category.deletedAt == null) {
                throw DomainException('Категория «${category.name}» уже есть');
            }
            deletedMatch = category;
        }

        if (existingId != null) {
            // Правка: обновляем имя/цвет, снимаем удаление, если правилась
            // удалённая категория. Скрытность встроенных сохраняется.
            final existing = await _categories.getById(existingId);
            if (existing == null) {
                throw const DomainException('Категория не найдена');
            }
            final newHidden = hidden ?? existing.isHidden;
            await _categories.update(Category(
                id: existingId,
                name: trimmed,
                kind: kind,
                icon: existing.icon,
                color: color,
                isBuiltIn: existing.isBuiltIn,
                isHidden: newHidden,
                sortOrder: existing.sortOrder,
            ));
            return;
        }

        if (deletedMatch != null) {
            // Воскрешение: снимаем пометку удаления, применяем цвет.
            await _categories.update(Category(
                id: deletedMatch.id,
                name: trimmed,
                kind: kind,
                icon: deletedMatch.icon,
                color: color,
                isBuiltIn: false,
                isHidden: false,
                sortOrder: deletedMatch.sortOrder,
            ));
            return;
        }

        await _categories.add(Category(
            id: _uuid.v4(),
            name: trimmed,
            kind: kind,
            icon: 'label',
            color: color,
            isBuiltIn: false,
            isHidden: false,
            sortOrder: 100,
        ));
    }
}

/// Удаление категории (PRD 6.3): если по ней нет живых операций —
/// физическое удаление строки; если есть — мягкое (имя остаётся
/// в старых операциях).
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
