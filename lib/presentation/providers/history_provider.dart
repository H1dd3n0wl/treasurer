import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/get_history_page.dart';

import 'repositories_providers.dart';

/// Все живые операции — единый источник для истории (PRD 7.2).
/// После мутаций инвалидируется.
final operationsProvider = FutureProvider<List<TxOperation>>(
    (ref) => ref.watch(transactionsRepositoryProvider).getAllLive(),
);

/// Активные фильтры истории.
final historyFiltersProvider =
    NotifierProvider<HistoryFiltersNotifier, HistoryFilters>(
        HistoryFiltersNotifier.new,
    );

class HistoryFiltersNotifier extends Notifier<HistoryFilters> {
    @override
    HistoryFilters build() => const HistoryFilters();

    void set(HistoryFilters filters) => state = filters;
}

/// Готовое представление истории с учётом фильтров: тонкая обёртка
/// над usecase'ом GetHistoryPage (SPEC 5), логика — в домене.
final historyViewProvider = Provider<HistoryView>((ref) {
    final operations = ref.watch(operationsProvider).value ?? const <TxOperation>[];
    final filters = ref.watch(historyFiltersProvider);
    return const GetHistoryPage()(operations: operations, filters: filters);
});
