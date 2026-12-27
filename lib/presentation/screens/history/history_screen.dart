import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/budget_provider.dart';
import '../../providers/catalog_providers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/usecases_providers.dart';
import '../../quick_add/quick_add_sheet.dart';

/// История операций (PRD 7.2): группы по дням с итогом расходов,
/// начисления — отдельной свёрнутой секцией; фильтры и поиск.
class HistoryScreen extends ConsumerWidget {
    const HistoryScreen({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final operationsAsync = ref.watch(operationsProvider);
        final view = ref.watch(historyViewProvider);
        final accounts =
            ref.watch(liveAccountsProvider).value ?? const <Account>[];
        final categories =
            ref.watch(allCategoriesProvider).value ?? const <Category>[];
        final filters = ref.watch(historyFiltersProvider);

        final accountNames = {for (final a in accounts) a.id: a.name};
        final categoryNames = {for (final c in categories) c.id: c.name};

        return Column(
            children: [
                Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                        title: Text(l10n.historyFilters),
                        children: [
                            Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                        TextField(
                                            key: const Key('history-search'),
                                            decoration: InputDecoration(
                                                hintText:
                                                    l10n.historySearchHint,
                                                prefixIcon:
                                                    const Icon(Icons.search),
                                                border:
                                                    const OutlineInputBorder(),
                                                isDense: true,
                                            ),
                                            onChanged: (value) => ref
                                                .read(historyFiltersProvider
                                                    .notifier)
                                                .state = filters.copyWith(
                                                query: value,
                                            ),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                            spacing: 8,
                                            children: [
                                                ChoiceChip(
                                                    label: Text(l10n
                                                        .historyTypeAll),
                                                    selected:
                                                        filters.type == null,
                                                    onSelected: (_) => ref
                                                        .read(historyFiltersProvider
                                                            .notifier)
                                                        .state = filters
                                                        .copyWith(
                                                            clearType: true),
                                                ),
                                                ChoiceChip(
                                                    label: Text(l10n
                                                        .quickAddTypeExpense),
                                                    selected:
                                                        filters.type ==
                                                            OperationType
                                                                .expense,
                                                    onSelected: (_) => ref
                                                        .read(historyFiltersProvider
                                                            .notifier)
                                                        .state = filters.copyWith(
                                                        type: OperationType
                                                            .expense,
                                                    ),
                                                ),
                                                ChoiceChip(
                                                    label: Text(l10n
                                                        .quickAddTypeIncome),
                                                    selected:
                                                        filters.type ==
                                                            OperationType
                                                                .income,
                                                    onSelected: (_) => ref
                                                        .read(historyFiltersProvider
                                                            .notifier)
                                                        .state = filters.copyWith(
                                                        type: OperationType
                                                            .income,
                                                    ),
                                                ),
                                                ChoiceChip(
                                                    label: Text(l10n
                                                        .quickAddTypeTransfer),
                                                    selected:
                                                        filters.type ==
                                                            OperationType
                                                                .transfer,
                                                    onSelected: (_) => ref
                                                        .read(historyFiltersProvider
                                                            .notifier)
                                                        .state = filters.copyWith(
                                                        type: OperationType
                                                            .transfer,
                                                    ),
                                                ),
                                            ],
                                        ),
                                        const SizedBox(height: 12),
                                        DropdownButtonFormField<String?>(
                                            initialValue:
                                                filters.accountId,
                                            decoration: InputDecoration(
                                                labelText:
                                                    l10n.historyAllAccounts,
                                                border:
                                                    const OutlineInputBorder(),
                                                isDense: true,
                                            ),
                                            items: [
                                                DropdownMenuItem<String?>(
                                                    value: null,
                                                    child: Text(l10n
                                                        .historyTypeAll),
                                                ),
                                                for (final account in accounts)
                                                    DropdownMenuItem<String?>(
                                                        value: account.id,
                                                        child: Text(
                                                            account.name),
                                                    ),
                                            ],
                                            onChanged: (value) => ref
                                                .read(historyFiltersProvider
                                                    .notifier)
                                                .state = filters.copyWith(
                                                accountId: value,
                                                clearAccount: value == null,
                                            ),
                                        ),
                                        const SizedBox(height: 12),
                                        DropdownButtonFormField<String?>(
                                            initialValue:
                                                filters.categoryId,
                                            decoration: InputDecoration(
                                                labelText: l10n
                                                    .historyAllCategories,
                                                border:
                                                    const OutlineInputBorder(),
                                                isDense: true,
                                            ),
                                            items: [
                                                DropdownMenuItem<String?>(
                                                    value: null,
                                                    child: Text(l10n
                                                        .historyTypeAll),
                                                ),
                                                for (final category
                                                    in categories)
                                                    DropdownMenuItem<String?>(
                                                        value: category.id,
                                                        child: Text(category
                                                            .name),
                                                    ),
                                            ],
                                            onChanged: (value) => ref
                                                .read(historyFiltersProvider
                                                    .notifier)
                                                .state = filters.copyWith(
                                                categoryId: value,
                                                clearCategory: value == null,
                                            ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                            children: [
                                                ActionChip(
                                                    avatar: const Icon(
                                                        Icons.date_range,
                                                        size: 18,
                                                    ),
                                                    label: Text(
                                                        filters.period == null
                                                            ? l10n
                                                                .historyPeriodAll
                                                            : '${formatDate(filters.period!.start)} – ${formatDate(filters.period!.end)}',
                                                    ),
                                                    onPressed: () async {
                                                        final picked =
                                                            await showDateRangePicker(
                                                            context: context,
                                                            firstDate:
                                                                DateTime(2020),
                                                            lastDate: DateTime
                                                                    .now()
                                                                .add(const Duration(
                                                                    days: 365)),
                                                        );
                                                        if (picked != null) {
                                                            ref.read(historyFiltersProvider
                                                                    .notifier)
                                                                .state = filters
                                                                .copyWith(
                                                                period:
                                                                    picked,
                                                            );
                                                        }
                                                    },
                                                ),
                                                if (filters.period != null)
                                                    IconButton(
                                                        onPressed: () => ref
                                                            .read(historyFiltersProvider
                                                                .notifier)
                                                            .state = filters
                                                            .copyWith(
                                                            clearPeriod:
                                                                true),
                                                        icon: const Icon(
                                                            Icons.close),
                                                    ),
                                            ],
                                        ),
                                    ],
                                ),
                            ),
                        ],
                    ),
                ),
                Expanded(
                    child: operationsAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (error, _) => Center(
                            child: Text(l10n.dashboardLoadError),
                        ),
                        data: (_) => _HistoryList(
                            view: view,
                            accountNames: accountNames,
                            categoryNames: categoryNames,
                        ),
                    ),
                ),
            ],
        );
    }
}

class _HistoryList extends ConsumerWidget {
    const _HistoryList({
        required this.view,
        required this.accountNames,
        required this.categoryNames,
    });

    final HistoryView view;
    final Map<String, String> accountNames;
    final Map<String, String> categoryNames;

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);

        if (view.groups.isEmpty && view.accruals.isEmpty) {
            return Center(child: Text(l10n.historyEmpty));
        }

        return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
                if (view.accruals.isNotEmpty)
                    Theme(
                        data: theme
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: EdgeInsets.zero,
                            title: Text(
                                '${l10n.historyAccrualsSection} (${view.accruals.length})',
                                style: theme.textTheme.titleSmall,
                            ),
                            children: [
                                for (final accrual in view.accruals)
                                    ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        dense: true,
                                        leading: const Icon(
                                            Icons.autorenew,
                                            color: Colors.teal,
                                        ),
                                        title: Text(l10n.opTypeAccrual),
                                        subtitle: Text(formatDayMonth(
                                            DateTime.fromMillisecondsSinceEpoch(
                                                accrual.dateMs,
                                            ),
                                        )),
                                        trailing: Text(
                                            '+${formatMinor(accrual.amountMinor)}',
                                            style: theme.textTheme.titleSmall,
                                        ),
                                    ),
                            ],
                        ),
                    ),
                for (final group in view.groups) ...[
                    Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 4),
                        child: Row(
                            children: [
                                Text(
                                    formatDayMonth(group.day),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                                const Spacer(),
                                Text(
                                    '-${formatMinor(group.expenseTotalMinor)}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                        color: theme.colorScheme.error,
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                            ],
                        ),
                    ),
                    for (final operation in group.operations)
                        _HistoryTile(
                            operation: operation,
                            accountNames: accountNames,
                            categoryNames: categoryNames,
                        ),
                ],
            ],
        );
    }
}

class _HistoryTile extends ConsumerWidget {
    const _HistoryTile({
        required this.operation,
        required this.accountNames,
        required this.categoryNames,
    });

    final TxOperation operation;
    final Map<String, String> accountNames;
    final Map<String, String> categoryNames;

    String get _accountName => accountNames[operation.accountId] ?? '';

    IconData get _icon => switch (operation.type) {
        OperationType.expense => Icons.arrow_downward,
        OperationType.income => Icons.arrow_upward,
        OperationType.transfer => Icons.swap_horiz,
        OperationType.accrual => Icons.autorenew,
    };

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);

        final title = switch (operation.type) {
            OperationType.expense => l10n.opTypeExpense,
            OperationType.income => l10n.opTypeIncome,
            OperationType.transfer => l10n.opTypeTransfer,
            OperationType.accrual => l10n.opTypeAccrual,
        };
        final subtitleParts = <String>[
            formatDayMonth(
                DateTime.fromMillisecondsSinceEpoch(operation.dateMs),
            ),
            _accountName,
            if (operation.categoryId != null)
                categoryNames[operation.categoryId] ?? '',
            if (operation.note != null && operation.note!.isNotEmpty)
                operation.note!,
        ];
        final amountLabel = switch (operation.type) {
            OperationType.expense => '-${formatMinor(operation.amountMinor)}',
            OperationType.income ||
            OperationType.accrual => '+${formatMinor(operation.amountMinor)}',
            OperationType.transfer => '~${formatMinor(operation.amountMinor)}',
        };

        return ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(_icon),
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
                subtitleParts.where((part) => part.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(amountLabel, style: theme.textTheme.titleSmall),
            onTap: () => _showDetails(context, ref),
        );
    }

    Future<void> _showDetails(BuildContext context, WidgetRef ref) async {
        final theme = Theme.of(context);

        await showModalBottomSheet<void>(
            context: context,
            builder: (sheetContext) {
                final sheetL10n = AppLocalizations.of(sheetContext)!;
                final rows = <(String, String)>[
                    (
                        sheetL10n.detailAccount,
                        _accountName,
                    ),
                    if (operation.type == OperationType.transfer &&
                        operation.accountToId != null)
                        (
                            sheetL10n.detailTransferTo,
                            accountNames[operation.accountToId!] ?? '',
                        ),
                    if (operation.categoryId != null)
                        (
                            sheetL10n.detailCategory,
                            categoryNames[operation.categoryId] ?? '',
                        ),
                    (
                        sheetL10n.detailDate,
                        formatDate(
                            DateTime.fromMillisecondsSinceEpoch(
                                operation.dateMs,
                            ),
                        ),
                    ),
                    if (operation.note != null && operation.note!.isNotEmpty)
                        (sheetL10n.detailNote, operation.note!),
                ];

                return SafeArea(
                    child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                                Text(
                                    formatMinor(operation.amountMinor),
                                    style: theme.textTheme.headlineSmall,
                                    textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                for (final (label, value) in rows)
                                    Padding(
                                        padding:
                                            const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                                SizedBox(
                                                    width: 110,
                                                    child: Text(
                                                        label,
                                                        style: theme.textTheme
                                                            .bodySmall
                                                            ?.copyWith(
                                                            color: theme
                                                                .colorScheme
                                                                .onSurfaceVariant,
                                                        ),
                                                    ),
                                                ),
                                                Expanded(
                                                    child: Text(value),
                                                ),
                                            ],
                                        ),
                                    ),
                                const SizedBox(height: 16),
                                Row(
                                    children: [
                                        Expanded(
                                            child: OutlinedButton.icon(
                                                onPressed: () {
                                                    // Закрываем шит деталей,
                                                    // редактирование открываем
                                                    // на контексте экрана.
                                                    Navigator.of(sheetContext)
                                                        .pop();
                                                    showQuickAddSheet(
                                                        context,
                                                        initial: operation,
                                                    );
                                                },
                                                icon: const Icon(Icons.edit),
                                                label: Text(sheetL10n.edit),
                                            ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                    foregroundColor: theme
                                                        .colorScheme.error,
                                                ),
                                                onPressed: () async {
                                                    // Захват до async-разрыва.
                                                    final messenger =
                                                        ScaffoldMessenger.of(
                                                            sheetContext,
                                                        );
                                                    final confirmed =
                                                        await showDialog<bool>(
                                                        context: sheetContext,
                                                        builder: (dialogContext) =>
                                                            AlertDialog(
                                                            title: Text(sheetL10n
                                                                .deleteOperationTitle),
                                                            content: Text(sheetL10n
                                                                .deleteOperationInfo),
                                                            actions: [
                                                                TextButton(
                                                                    onPressed: () =>
                                                                        Navigator.of(
                                                                                dialogContext)
                                                                            .pop(false),
                                                                    child: Text(sheetL10n
                                                                        .cancel),
                                                                ),
                                                                FilledButton(
                                                                    onPressed: () =>
                                                                        Navigator.of(
                                                                                dialogContext)
                                                                            .pop(true),
                                                                    child: Text(sheetL10n
                                                                        .delete),
                                                                ),
                                                            ],
                                                        ),
                                                    );
                                                    if (confirmed != true) return;
                                                    try {
                                                        await ref
                                                            .read(
                                                                deleteOperationProvider,
                                                            )(
                                                            operation.id,
                                                        );
                                                        ref.invalidate(
                                                            operationsProvider,
                                                        );
                                                        ref.invalidate(
                                                            dashboardProvider,
                                                        );
                                                        ref.invalidate(
                                                            budgetProvider,
                                                        );
                                                        if (sheetContext.mounted) {
                                                            Navigator.of(
                                                                sheetContext,
                                                            ).pop();
                                                        }
                                                        messenger.showSnackBar(
                                                            SnackBar(
                                                                content: Text(sheetL10n
                                                                    .snackbarDeleted),
                                                            ),
                                                        );
                                                    } on DomainException catch (error) {
                                                        messenger.showSnackBar(
                                                            SnackBar(
                                                                content:
                                                                    Text(error.message),
                                                            ),
                                                        );
                                                    }
                                                },
                                                icon: const Icon(Icons.delete),
                                                label: Text(sheetL10n.delete),
                                            ),
                                        ),
                                    ],
                                ),
                            ],
                        ),
                    ),
                );
            },
        );
    }
}
