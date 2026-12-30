import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';

import 'package:treasurer/presentation/providers/dashboard_provider.dart';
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

/// Список счетов с поддержкой перетаскивания (PRD 7.6): порядок меняется
/// оптимистично и сохраняется в БД ПОСЛЕ завершения жеста — чтобы не
/// грузить UI (замечание владельца о подтормаживаниях от 28.12).
final accountsOrderProvider =
    AsyncNotifierProvider<AccountsOrderNotifier, List<Account>>(
        AccountsOrderNotifier.new,
    );

class AccountsOrderNotifier extends AsyncNotifier<List<Account>> {
    @override
    Future<List<Account>> build() =>
        ref.watch(accountsRepositoryProvider).getAllLive();

    /// Перетаскивание. [newIndex] уже скорректирован API onReorderItem —
    /// классическая поправка newIndex -= 1 НЕ нужна (и вызывала
    /// «перескок» при перетаскивании вниз).
    Future<void> reorder(int oldIndex, int newIndex) async {
        // Riverpod 3: .value возвращает данные или null во время загрузки.
        final order = state.value;
        if (order == null || oldIndex == newIndex) return;

        final reordered = [...order];
        final moved = reordered.removeAt(oldIndex);
        reordered.insert(newIndex, moved);

        state = AsyncData(reordered);
        await _persistOrder(reordered);
    }

    Future<void> _persistOrder(List<Account> accounts) async {
        final repository = ref.read(accountsRepositoryProvider);
        for (var i = 0; i < accounts.length; i++) {
            final account = accounts[i];
            if (account.sortOrder != i) {
                await repository.update(Account(
                    id: account.id,
                    name: account.name,
                    kind: account.kind,
                    icon: account.icon,
                    color: account.color,
                    initialBalanceMinor: account.initialBalanceMinor,
                    sortOrder: i,
                    createdAtMs: account.createdAtMs,
                ));
            }
        }
        ref.invalidate(liveAccountsProvider);
        ref.invalidate(dashboardProvider);
    }

    /// Перезагрузка после диалогов (создание/правка/удаление счёта).
    Future<void> reload() async {
        state = await AsyncValue.guard(
            () => ref.read(accountsRepositoryProvider).getAllLive(),
        );
    }
}

/// Имена ВСЕХ категорий, включая мягко удалённые: операции, созданные
/// до удаления категории, продолжают показывать её название.
final categoryNamesProvider = FutureProvider<Map<String, String>>(
    (ref) async {
        final all =
            await ref.watch(categoriesRepositoryProvider).getAllIncludingDeleted();
        return {for (final category in all) category.id: category.name};
    },
);
