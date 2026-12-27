import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/budget_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/usecases_providers.dart';
import '../../quick_add/set_rate_dialog.dart';

/// Экран «Бюджет» — контроль локального баланса (PRD 7.4): баланс,
/// допустимый минус и остаток до него, норма с историей, буфер, график.
class BudgetScreen extends ConsumerWidget {
    const BudgetScreen({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final budget = ref.watch(budgetProvider);

        return budget.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        Text(l10n.dashboardLoadError),
                        const SizedBox(height: 8),
                        FilledButton(
                            onPressed: () => ref.invalidate(budgetProvider),
                            child: Text(l10n.retry),
                        ),
                    ],
                ),
            ),
            data: (data) => RefreshIndicator(
                onRefresh: () async {
                    ref.invalidate(budgetProvider);
                    await ref.read(budgetProvider.future);
                },
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    children: [
                        _BalanceStatusCard(data: data),
                        const SizedBox(height: 12),
                        _NormCard(data: data),
                        const SizedBox(height: 12),
                        _ChartCard(data: data),
                    ],
                ),
            ),
        );
    }
}

class _BalanceStatusCard extends ConsumerWidget {
    const _BalanceStatusCard({required this.data});

    final BudgetData data;

    Future<void> _confirmCloseMinus(BuildContext context, WidgetRef ref) async {
        final bufferBalance =
            data.snapshot.balanceOf(data.snapshot.bufferAccountId);
        if (bufferBalance <= 0) return;

        final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
                final dialogL10n = AppLocalizations.of(dialogContext)!;
                return AlertDialog(
                    title: Text(dialogL10n.closeMinusTitle),
                    content: Text(
                        dialogL10n.closeMinusInfo(formatMinor(bufferBalance)),
                    ),
                    actions: [
                        TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(false),
                            child: Text(dialogL10n.cancel),
                        ),
                        FilledButton(
                            onPressed: () => Navigator.of(dialogContext).pop(true),
                            child: Text(dialogL10n.closeMinusConfirm),
                        ),
                    ],
                );
            },
        );
        if (confirmed != true || !context.mounted) return;

        final messenger = ScaffoldMessenger.of(context);
        try {
            await ref.read(saveTransferProvider)(
                amountMinor: bufferBalance,
                fromAccountId: data.snapshot.bufferAccountId,
                toAccountId: data.snapshot.mainAccountId,
            );
            ref.invalidate(budgetProvider);
            ref.invalidate(dashboardProvider);
        } on DomainException catch (error) {
            messenger.showSnackBar(SnackBar(content: Text(error.message)));
        }
    }

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final balance = data.snapshot.localBalanceMinor;
        final bufferBalance = data.snapshot.balanceOf(data.snapshot.bufferAccountId);

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            l10n.dashboardLocalBalance,
                            style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                            ),
                        ),
                        Text(
                            formatMinor(balance),
                            style: theme.textTheme.displaySmall?.copyWith(
                                color: balance < 0
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                            ),
                        ),
                        const Divider(),
                        Row(
                            children: [
                                Text(l10n.budgetThreshold),
                                const Spacer(),
                                Text(
                                    data.thresholdMinor == 0
                                        ? l10n.budgetNoMinusAllowed
                                        : formatMinor(-data.thresholdMinor),
                                    style: theme.textTheme.bodyLarge,
                                ),
                            ],
                        ),
                        Row(
                            children: [
                                Text(l10n.budgetRemaining),
                                const Spacer(),
                                Text(
                                    formatMinor(data.remainingToThresholdMinor),
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                        color: data.isBelowThreshold
                                            ? theme.colorScheme.error
                                            : null,
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                            ],
                        ),
                        if (data.isBelowThreshold)
                            Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                    l10n.budgetBelowThreshold,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.error,
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                            ),
                        const Divider(),
                        Row(
                            children: [
                                Text(l10n.dashboardBufferBalance),
                                const Spacer(),
                                Text(
                                    formatMinor(bufferBalance),
                                    style: theme.textTheme.bodyLarge,
                                ),
                            ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                            onPressed: bufferBalance > 0
                                ? () => _confirmCloseMinus(context, ref)
                                : null,
                            child: Text(l10n.dashboardCloseMinus),
                        ),
                    ],
                ),
            ),
        );
    }
}

class _NormCard extends ConsumerWidget {
    const _NormCard({required this.data});

    final BudgetData data;

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final records = data.normHistory.reversed.toList();

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Row(
                            children: [
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                            Text(
                                                l10n.budgetCurrentNorm,
                                                style: theme.textTheme.labelLarge
                                                    ?.copyWith(
                                                color: theme
                                                    .colorScheme.onSurfaceVariant,
                                            ),
                                            ),
                                            Text(
                                                data.currentRate == null
                                                    ? l10n.dashboardSetRateHint
                                                    : '+${formatMinor(data.currentRate!.rateMinor)}',
                                                style: theme.textTheme.titleLarge
                                                    ?.copyWith(
                                                color: data.currentRate == null
                                                    ? theme.colorScheme.error
                                                    : null,
                                            ),
                                            ),
                                        ],
                                    ),
                                ),
                                FilledButton.tonal(
                                    onPressed: () => showSetRateDialog(
                                        context,
                                        ref,
                                        currentRateMinor:
                                            data.currentRate?.rateMinor,
                                    ),
                                    child: Text(l10n.budgetChangeNorm),
                                ),
                            ],
                        ),
                        if (records.length > 1) ...[
                            const Divider(),
                            Text(
                                l10n.budgetNormHistory,
                                style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                ),
                            ),
                            const SizedBox(height: 4),
                            for (final record in records)
                                Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                        children: [
                                            Text(formatDate(
                                                DateTime.fromMillisecondsSinceEpoch(
                                                    record.effectiveFromMs,
                                                ),
                                            )),
                                            const Spacer(),
                                            Text(formatMinor(record.rateMinor)),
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

class _ChartCard extends StatelessWidget {
    const _ChartCard({required this.data});

    final BudgetData data;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final points = data.balanceByDayMinor;
        // Интервал подписей левой оси — без налипания чисел.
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
                                                        value.toInt();
                                                    if (index < 0 ||
                                                        index >= points.length) {
                                                        return const SizedBox
                                                            .shrink();
                                                    }
                                                    final day = DateTime.now()
                                                        .subtract(Duration(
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
