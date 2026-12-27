import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';

import 'repositories_providers.dart';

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
