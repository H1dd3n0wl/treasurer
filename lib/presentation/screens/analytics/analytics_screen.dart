import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/analytics_provider.dart';
import '../../providers/catalog_providers.dart';
import '../../providers/history_provider.dart';

/// Экран «Аналитика» (PRD 7.5): круговая по категориям, динамика по
/// месяцам, сравнение периодов и топ операций.
class AnalyticsScreen extends ConsumerWidget {
    const AnalyticsScreen({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final operationsAsync = ref.watch(operationsProvider);
        final data = ref.watch(analyticsProvider);
        final filters = ref.watch(analyticsFiltersProvider);
        final categories =
            ref.watch(allCategoriesProvider).value ?? const [];

        return Column(
            children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                        children: [
                            ChoiceChip(
                                label: Text(l10n.analyticsPeriodCurrentMonth),
                                selected: filters.period == null,
                                onSelected: (_) => ref
                                    .read(analyticsFiltersProvider.notifier)
                                    .state = const AnalyticsFilters(),
                            ),
                            const SizedBox(width: 8),
                            ActionChip(
                                label: Text(
                                    filters.period == null
                                        ? l10n.analyticsPeriodCustom
                                        : '${formatDate(filters.period!.start)} – ${formatDate(filters.period!.end)}',
                                ),
                                onPressed: () async {
                                    final picked = await showDateRangePicker(
                                        context: context,
                                        firstDate: DateTime(2020),
                                        lastDate: DateTime.now()
                                            .add(const Duration(days: 365)),
                                    );
                                    if (picked != null) {
                                        ref.read(analyticsFiltersProvider.notifier)
                                            .state = AnalyticsFilters(
                                            period: picked,
                                        );
                                    }
                                },
                            ),
                        ],
                    ),
                ),
                Expanded(
                    child: operationsAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (error, _) =>
                            Center(child: Text(l10n.dashboardLoadError)),
                        data: (_) => ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding:
                                const EdgeInsets.fromLTRB(16, 12, 16, 96),
                            children: [
                                _PieCard(data: data, categories: categories),
                                const SizedBox(height: 12),
                                _MonthlyCard(data: data),
                                const SizedBox(height: 12),
                                _ComparisonCard(data: data),
                                const SizedBox(height: 12),
                                _BalanceChartCard(data: data),
                                const SizedBox(height: 12),
                                _TopCard(data: data, categories: categories),
                            ],
                        ),
                    ),
                ),
            ],
        );
    }
}

class _PieCard extends StatelessWidget {
    const _PieCard({required this.data, required this.categories});

    final AnalyticsData data;
    final List<Category> categories;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            '${l10n.analyticsTotalExpense}: ${formatMinor(data.totalExpenseMinor)}',
                            style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        if (data.categoryShares.isEmpty)
                            Padding(
                                padding: const EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                    child: Text(l10n.analyticsNoData),
                                ),
                            )
                        else ...[
                            SizedBox(
                                height: 180,
                                child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                        PieChart(
                                            PieChartData(
                                                // Зазор между секторами и
                                                // скруглённые углы — сектора
                                                // с одним цветом остаются
                                                // различимы (решение
                                                // владельца от 28.12).
                                                sectionsSpace: 4,
                                                centerSpaceRadius: 44,
                                                sections: [
                                                    for (final share
                                                        in data.categoryShares)
                                                        PieChartSectionData(
                                                            value: share
                                                                .amountMinor
                                                                .toDouble(),
                                                            color: Color(
                                                                share.color,
                                                            ),
                                                            radius: 42,
                                                            showTitle: false,
                                                            cornerRadius: 8,
                                                        ),
                                                ],
                                            ),
                                        ),
                                        Text(
                                            formatMinor(
                                                data.totalExpenseMinor,
                                            ),
                                            style: theme.textTheme.titleMedium,
                                            textAlign: TextAlign.center,
                                        ),
                                    ],
                                ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                                l10n.analyticsByCategory,
                                style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            for (final share in data.categoryShares)
                                Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                        children: [
                                            Container(
                                                width: 12,
                                                height: 12,
                                                decoration: BoxDecoration(
                                                    color: Color(share.color),
                                                    shape: BoxShape.circle,
                                                ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(child: Text(share.name)),
                                            Text(
                                                '${(share.share * 100).round()}%',
                                                style: theme.textTheme.bodySmall,
                                            ),
                                            const SizedBox(width: 12),
                                            SizedBox(
                                                width: 90,
                                                child: Text(
                                                    formatMinor(
                                                        share.amountMinor,
                                                    ),
                                                    textAlign: TextAlign.right,
                                                    style: theme
                                                        .textTheme.titleSmall,
                                                ),
                                            ),
                                        ],
                                    ),
                                ),
                        ],
                    ],
                ),
            ),
        );
    }
}

class _MonthlyCard extends StatelessWidget {
    const _MonthlyCard({required this.data});

    final AnalyticsData data;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final values = data.monthlyExpensesMinor;
        final maxValue = values.fold(1, (a, b) => a > b ? a : b) / 100;
        // Явный интервал подписей — иначе соседние числа налипают
        // (замечание с телефона).
        final leftInterval =
            maxValue > 3 ? (maxValue / 3).roundToDouble() : 1.0;

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            l10n.analyticsMonthly,
                            style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                            height: 160,
                            child: BarChart(
                                BarChartData(
                                    maxY: maxValue * 1.15,
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    titlesData: FlTitlesData(
                                        leftTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                                showTitles: true,
                                                reservedSize: 40,
                                                interval: leftInterval,
                                                getTitlesWidget: (value, meta) =>
                                                    Text(
                                                        value.toInt().toString(),
                                                        style: theme.textTheme
                                                            .labelSmall,
                                                    ),
                                            ),
                                        ),
                                        rightTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false),
                                        ),
                                        topTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false),
                                        ),
                                        bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                                showTitles: true,
                                                getTitlesWidget:
                                                    (value, meta) {
                                                    final index =
                                                        value.toInt();
                                                    if (index < 0 ||
                                                        index >= data.monthLabels
                                                            .length) {
                                                        return const SizedBox
                                                            .shrink();
                                                    }
                                                    return Padding(
                                                        padding: const EdgeInsets
                                                            .only(top: 4),
                                                        child: Text(
                                                            data.monthLabels[
                                                                index],
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall,
                                                        ),
                                                    );
                                                },
                                            ),
                                        ),
                                    ),
                                    barGroups: [
                                        for (var i = 0; i < values.length; i++)
                                            BarChartGroupData(
                                                x: i,
                                                barRods: [
                                                    BarChartRodData(
                                                        toY:
                                                            values[i] / 100,
                                                        color: theme
                                                            .colorScheme.primary,
                                                        width: 18,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                                4,
                                                            ),
                                                    ),
                                                ],
                                            ),
                                    ],
                                    barTouchData: BarTouchData(
                                        touchTooltipData: BarTouchTooltipData(
                                            getTooltipItem: (group, groupIndex,
                                                rod, rodIndex) =>
                                                BarTooltipItem(
                                                    formatMinor(
                                                        rod.toY.round() * 100,
                                                    ),
                                                    theme.textTheme.labelMedium!,
                                                ),
                                        ),
                                    ),
                                ),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}

class _ComparisonCard extends StatelessWidget {
    const _ComparisonCard({required this.data});

    final AnalyticsData data;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final change = data.changePercent;

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            l10n.analyticsComparison,
                            style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        Row(
                            children: [
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                            Text(
                                                l10n.analyticsThisMonth,
                                                style: theme.textTheme.labelMedium
                                                    ?.copyWith(
                                                color: theme
                                                    .colorScheme.onSurfaceVariant,
                                            ),
                                            ),
                                            Text(
                                                formatMinor(
                                                    data.thisMonthExpenseMinor,
                                                ),
                                                style: theme.textTheme.titleLarge,
                                            ),
                                        ],
                                    ),
                                ),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                            Text(
                                                l10n.analyticsPrevMonth,
                                                style: theme.textTheme.labelMedium
                                                    ?.copyWith(
                                                color: theme
                                                    .colorScheme.onSurfaceVariant,
                                            ),
                                            ),
                                            Text(
                                                formatMinor(
                                                    data.prevMonthExpenseMinor,
                                                ),
                                                style: theme.textTheme.titleLarge,
                                            ),
                                        ],
                                    ),
                                ),
                            ],
                        ),
                        const SizedBox(height: 12),
                        if (change == null)
                            Text(
                                l10n.analyticsNoComparison,
                                style: theme.textTheme.bodySmall,
                            )
                        else
                            Row(
                                children: [
                                    Icon(
                                        change > 0
                                            ? Icons.arrow_upward
                                            : Icons.arrow_downward,
                                        size: 18,
                                        color: change > 0
                                            ? theme.colorScheme.error
                                            : theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                        change > 0
                                            ? '+${change.round()}%'
                                            : '${change.round()}%',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                            color: change > 0
                                                ? theme.colorScheme.error
                                                : theme.colorScheme.primary,
                                        ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                        change > 0
                                            ? l10n.analyticsGrowth
                                            : l10n.analyticsDecline,
                                        style: theme.textTheme.bodySmall,
                                    ),
                                ],
                            ),
                    ],
                ),
            ),
        );
    }
}

/// График локального баланса за 30 дней — перенесён из удалённого
/// экрана «Бюджет» (PRD 7.5). Подписи по X: явные minX/maxX и интервал 7,
/// чтобы даты не накладывались друг на друга (замечание владельца).
class _BalanceChartCard extends StatelessWidget {
    const _BalanceChartCard({required this.data});

    final AnalyticsData data;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final points = data.balanceByDayMinor;
        final now = DateTime.now();
        final maxAbs =
            points.fold(1, (a, b) => a.abs() > b.abs() ? a.abs() : b.abs()) /
                100;
        final leftInterval = maxAbs > 3 ? (maxAbs / 3).roundToDouble() : 1.0;

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            l10n.budgetBalanceChart,
                            style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                            height: 180,
                            child: LineChart(
                                LineChartData(
                                    minX: 0,
                                    maxX: (points.length - 1).toDouble(),
                                    gridData: const FlGridData(show: false),
                                    borderData: FlBorderData(show: false),
                                    titlesData: FlTitlesData(
                                        topTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false),
                                        ),
                                        rightTitles: const AxisTitles(
                                            sideTitles:
                                                SideTitles(showTitles: false),
                                        ),
                                        leftTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                                showTitles: true,
                                                reservedSize: 48,
                                                interval: leftInterval,
                                                getTitlesWidget: (value, meta) =>
                                                    Text(
                                                        value.toInt().toString(),
                                                        style: theme.textTheme
                                                            .labelSmall,
                                                    ),
                                            ),
                                        ),
                                        bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                                showTitles: true,
                                                interval: 7,
                                                getTitlesWidget: (value, meta) {
                                                    final index =
                                                        value.round();
                                                    if (index < 0 ||
                                                        index >= points.length) {
                                                        return const SizedBox
                                                            .shrink();
                                                    }
                                                    // Краевые подписи у
                                                    // последнего дня налипают
                                                    // на соседнюю (замечание
                                                    // владельца) — скрываем.
                                                    if (index >=
                                                        points.length - 2) {
                                                        return const SizedBox
                                                            .shrink();
                                                    }
                                                    final day = now.subtract(
                                                        Duration(
                                                        days: points.length -
                                                            1 -
                                                            index,
                                                    ));
                                                    return Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(top: 4),
                                                        child: Text(
                                                            formatDayMonth(day),
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall,
                                                        ),
                                                    );
                                                },
                                            ),
                                        ),
                                    ),
                                    lineBarsData: [
                                        LineChartBarData(
                                            spots: [
                                                for (var i = 0;
                                                    i < points.length;
                                                    i++)
                                                    FlSpot(
                                                        i.toDouble(),
                                                        points[i] / 100,
                                                    ),
                                            ],
                                            isCurved: true,
                                            preventCurveOverShooting: true,
                                            color: theme.colorScheme.primary,
                                            barWidth: 2,
                                            dotData: const FlDotData(
                                                show: false,
                                            ),
                                            belowBarData: BarAreaData(
                                                show: true,
                                                color: theme.colorScheme.primary
                                                    .withValues(alpha: 0.12),
                                            ),
                                        ),
                                    ],
                                    lineTouchData: LineTouchData(
                                        touchTooltipData:
                                            LineTouchTooltipData(
                                            getTooltipItems: (spots) => [
                                                for (final spot in spots)
                                                    LineTooltipItem(
                                                        formatMinor(
                                                            (spot.y * 100)
                                                                .round(),
                                                        ),
                                                        theme.textTheme
                                                            .labelMedium!,
                                                    ),
                                            ],
                                        ),
                                    ),
                                ),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}

class _TopCard extends StatelessWidget {
    const _TopCard({required this.data, required this.categories});

    final AnalyticsData data;
    final List<Category> categories;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final categoryById = {
            for (final category in categories) category.id: category,
        };

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            l10n.analyticsTopOperations,
                            style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (data.topOperations.isEmpty)
                            Text(l10n.analyticsNoData)
                        else
                            for (final operation in data.topOperations)
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    leading: Text(
                                        formatDayMonth(
                                            DateTime.fromMillisecondsSinceEpoch(
                                                operation.dateMs,
                                            ),
                                        ),
                                        style: theme.textTheme.labelMedium,
                                    ),
                                    title: Text(
                                        operation.note?.isNotEmpty == true
                                            ? operation.note!
                                            : categoryById[operation.categoryId]
                                                    ?.name ??
                                                l10n.opTypeExpense,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: Text(
                                        '-${formatMinor(operation.amountMinor)}',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                            color: theme.colorScheme.error,
                                        ),
                                    ),
                                ),
                    ],
                ),
            ),
        );
    }
}
