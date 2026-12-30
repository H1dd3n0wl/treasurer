import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/get_analytics.dart';

import 'catalog_providers.dart';
import 'history_provider.dart';

/// Фильтры аналитики (PRD 7.5): период null — текущий месяц.
final analyticsFiltersProvider =
    NotifierProvider<AnalyticsFiltersNotifier, AnalyticsFilters>(
        AnalyticsFiltersNotifier.new,
    );

class AnalyticsFiltersNotifier extends Notifier<AnalyticsFilters> {
    @override
    AnalyticsFilters build() => const AnalyticsFilters();

    void set(AnalyticsFilters filters) => state = filters;
}

/// Готовая аналитика с учётом выбранного периода: тонкая обёртка
/// над usecase'ом GetAnalytics (SPEC 5), логика — в домене.
final analyticsProvider = Provider<AnalyticsData>((ref) {
    final operations =
        ref.watch(operationsProvider).value ?? const <TxOperation>[];
    // Включая удалённые: старые операции удалённой категории должны
    // показывать её имя и цвет (замечание владельца от 28.12).
    final categories = ref.watch(allCategoriesIncludingDeletedProvider).value ??
        const <Category>[];
    final accounts = ref.watch(liveAccountsProvider).value ?? const <Account>[];
    final filters = ref.watch(analyticsFiltersProvider);
    return const GetAnalytics()(
        operations: operations,
        categories: categories,
        accounts: accounts,
        filters: filters,
        now: DateTime.now(),
    );
});
