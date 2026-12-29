import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:material_ui/material_ui.dart' show DateTimeRange;

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/operation.dart';

import 'package:treasurer/presentation/providers/repositories_providers.dart';

/// Все живые операции — единый источник для истории (PRD 7.2).
/// После мутаций инвалидируется.
final operationsProvider = FutureProvider<List<TxOperation>>(
    (ref) => ref.watch(transactionsRepositoryProvider).getAllLive(),
);

/// Активные фильтры истории.
class HistoryFilters {
    const HistoryFilters({
        this.type,
        this.accountId,
        this.categoryId,
        this.period,
        this.query = '',
    });

    final OperationType? type;
    final String? accountId;
    final String? categoryId;
    final DateTimeRange? period;
    final String query;

    bool get isEmpty =>
        type == null &&
        accountId == null &&
        categoryId == null &&
        period == null &&
        query.isEmpty;

    HistoryFilters copyWith({
        OperationType? type,
        String? accountId,
        String? categoryId,
        DateTimeRange? period,
        String? query,
        bool clearType = false,
        bool clearAccount = false,
        bool clearCategory = false,
        bool clearPeriod = false,
    }) =>
        HistoryFilters(
            type: clearType ? null : (type ?? this.type),
            accountId: clearAccount ? null : (accountId ?? this.accountId),
            categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
            period: clearPeriod ? null : (period ?? this.period),
            query: query ?? this.query,
        );
}

final historyFiltersProvider = StateProvider<HistoryFilters>(
    (ref) => const HistoryFilters(),
);

/// Группа операций одного дня (начисления не входят).
class HistoryDayGroup {
    const HistoryDayGroup({
        required this.day,
        required this.operations,
        required this.expenseTotalMinor,
    });

    final DateTime day;
    final List<TxOperation> operations;

    /// Итог расходов за день (PRD 7.2).
    final int expenseTotalMinor;
}

/// Представление истории: группы по дням + начисления отдельной секцией.
class HistoryView {
    const HistoryView({required this.groups, required this.accruals});

    final List<HistoryDayGroup> groups;
    final List<TxOperation> accruals;
}

/// Фильтрует и группирует операции (чистая функция — удобно тестировать).
HistoryView buildHistoryView(
    List<TxOperation> operations,
    HistoryFilters filters,
) {
    bool matches(TxOperation op, {required bool isAccrual}) {
        // Фильтр типа не действует на начисления (их секция отдельная).
        if (!isAccrual && filters.type != null && op.type != filters.type) {
            return false;
        }
        if (filters.accountId != null &&
            op.accountId != filters.accountId &&
            op.accountToId != filters.accountId) {
            return false;
        }
        if (filters.categoryId != null && op.categoryId != filters.categoryId) {
            return false;
        }
        if (filters.period != null) {
            final startMs =
                localMidnight(filters.period!.start).millisecondsSinceEpoch;
            final endMs =
                nextDay(localMidnight(filters.period!.end)).millisecondsSinceEpoch;
            if (op.dateMs < startMs || op.dateMs >= endMs) return false;
        }
        final query = filters.query.trim().toLowerCase();
        if (query.isNotEmpty &&
            !(op.note ?? '').toLowerCase().contains(query)) {
            return false;
        }
        return true;
    }

    final accruals = <TxOperation>[];
    final regular = <TxOperation>[];
    for (final op in operations) {
        final isAccrual = op.type == OperationType.accrual;
        if (matches(op, isAccrual: isAccrual)) {
            (isAccrual ? accruals : regular).add(op);
        }
    }

    // Группировка по локальным дням, от новых к старым.
    regular.sort((a, b) => b.dateMs.compareTo(a.dateMs));
    final byDay = <DateTime, List<TxOperation>>{};
    for (final op in regular) {
        final day =
            localMidnight(DateTime.fromMillisecondsSinceEpoch(op.dateMs));
        byDay.putIfAbsent(day, () => <TxOperation>[]).add(op);
    }
    final groups = byDay.entries.map((entry) {
        final expenseTotal = entry.value
            .where((op) => op.type == OperationType.expense)
            .fold(0, (sum, op) => sum + op.amountMinor);
        return HistoryDayGroup(
            day: entry.key,
            operations: entry.value,
            expenseTotalMinor: expenseTotal,
        );
    }).toList()
      ..sort((a, b) => b.day.compareTo(a.day));

    accruals.sort((a, b) => b.dateMs.compareTo(a.dateMs));

    return HistoryView(groups: groups, accruals: accruals);
}

/// Готовое представление истории с учётом фильтров.
final historyViewProvider = Provider<HistoryView>((ref) {
    final operations = ref.watch(operationsProvider).value ?? const <TxOperation>[];
    final filters = ref.watch(historyFiltersProvider);
    return buildHistoryView(operations, filters);
});
