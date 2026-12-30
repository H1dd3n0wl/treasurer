import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;

import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/get_history_page.dart';

import 'repositories_providers.dart';

/// Все живые операции — единый источник для истории (PRD 7.2).
/// После мутаций инвалидируется.
final operationsProvider = FutureProvider<List<TxOperation>>(
    (ref) => ref.watch(transactionsRepositoryProvider).getAllLive(),
);

/// Активные фильтры истории.
final historyFiltersProvider = StateProvider<HistoryFilters>(
    (ref) => const HistoryFilters(),
);

/// Готовое представление истории с учётом фильтров: тонкая обёртка
/// над usecase'ом GetHistoryPage (SPEC 5), логика — в домене.
final historyViewProvider = Provider<HistoryView>((ref) {
    final operations = ref.watch(operationsProvider).value ?? const <TxOperation>[];
    final filters = ref.watch(historyFiltersProvider);
    return const GetHistoryPage()(operations: operations, filters: filters);
});
