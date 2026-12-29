import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';

import 'package:treasurer/presentation/providers/repositories_providers.dart';

/// Провайдеры-справочники для форм ввода: категории и счета.

final expenseCategoriesProvider = FutureProvider<List<Category>>(
    (ref) => ref.watch(categoriesRepositoryProvider).getByKind(CategoryKind.expense),
);

final incomeCategoriesProvider = FutureProvider<List<Category>>(
    (ref) => ref.watch(categoriesRepositoryProvider).getByKind(CategoryKind.income),
);

final liveAccountsProvider = FutureProvider<List<Account>>(
    (ref) => ref.watch(accountsRepositoryProvider).getAllLive(),
);

/// Все живые категории, включая скрытые (нужны для отображения имён
/// в истории операций).
final allCategoriesProvider = FutureProvider<List<Category>>(
    (ref) => ref.watch(categoriesRepositoryProvider).getAllLive(),
);

/// ВСЕ категории, включая мягко удалённые: аналитика по старым операциям
/// удалённой категории должна показывать её имя и цвет, а не «Прочее».
final allCategoriesIncludingDeletedProvider = FutureProvider<List<Category>>(
    (ref) => ref.watch(categoriesRepositoryProvider).getAllIncludingDeleted(),
);

/// Имена ВСЕХ категорий, включая мягко удалённые: операции, созданные
/// до удаления категории, продолжают показывать её название.
final categoryNamesProvider = FutureProvider<Map<String, String>>(
    (ref) async {
        final all =
            await ref.watch(categoriesRepositoryProvider).getAllIncludingDeleted();
        return {for (final category in all) category.id: category.name};
    },
);
