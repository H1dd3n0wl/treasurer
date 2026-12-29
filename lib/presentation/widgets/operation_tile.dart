import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'accrual_label.dart';

/// Вариант тайла операции.
enum OperationTileVariant {
    /// Дашборд («Последние операции»): подпись — дата и комментарий,
    /// иконка и сумма окрашены по типу операции.
    compact,

    /// История: плотная вёрстка, подпись — дата, счёт, категория
    /// и комментарий.
    detailed,
}

/// Тайл одной операции журнала — общая вёрстка для дашборда и истории.
class OperationTile extends StatelessWidget {
    const OperationTile({
        super.key,
        required this.operation,
        required this.accountNames,
        this.categoryNames = const {},
        this.variant = OperationTileVariant.compact,
        this.onTap,
    });

    final TxOperation operation;

    /// Имена счетов по id (включая удалённые — перевод показывает ОБА
    /// счёта, замечание владельца от 28.12).
    final Map<String, String> accountNames;

    /// Имена категорий по id — для варианта [OperationTileVariant.detailed].
    final Map<String, String> categoryNames;

    final OperationTileVariant variant;

    final VoidCallback? onTap;

    IconData get _icon => switch (operation.type) {
        OperationType.expense => Icons.arrow_downward,
        OperationType.income => Icons.arrow_upward,
        OperationType.transfer => Icons.swap_horiz,
        OperationType.accrual => Icons.autorenew,
    };

    Color _amountColor(ColorScheme colors) => switch (operation.type) {
        OperationType.expense => colors.error,
        OperationType.income || OperationType.accrual => colors.primary,
        OperationType.transfer => colors.onSurfaceVariant,
    };

    String _title(AppLocalizations l10n) => switch (operation.type) {
        OperationType.expense => l10n.opTypeExpense,
        OperationType.income => l10n.opTypeIncome,
        OperationType.transfer =>
            '${accountNames[operation.accountId] ?? '?'} → '
                '${accountNames[operation.accountToId] ?? '?'}',
        OperationType.accrual => l10n.opTypeAccrual,
    };

    String get _amountLabel => switch (operation.type) {
        OperationType.expense => '-${formatMinor(operation.amountMinor)}',
        OperationType.income ||
        OperationType.accrual => '+${formatMinor(operation.amountMinor)}',
        OperationType.transfer => '~${formatMinor(operation.amountMinor)}',
    };

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final detailed = variant == OperationTileVariant.detailed;
        final date = DateTime.fromMillisecondsSinceEpoch(operation.dateMs);

        // Начисление — с явным периодом (решение владельца от 29.12),
        // остальные — дата и комментарий.
        final compactSubtitle = operation.type == OperationType.accrual
            ? accrualSubtitle(l10n, operation)
            : operation.note == null
                ? formatDayMonth(date)
                : '${formatDayMonth(date)} · ${operation.note}';
        final detailedSubtitle = [
            formatDayMonth(date),
            if (operation.type != OperationType.transfer)
                accountNames[operation.accountId] ?? '',
            if (operation.categoryId != null)
                categoryNames[operation.categoryId] ?? '',
            if (operation.note != null && operation.note!.isNotEmpty)
                operation.note!,
        ].where((part) => part.isNotEmpty).join(' · ');

        final amountStyle = detailed
            ? theme.textTheme.titleSmall
            : theme.textTheme.titleMedium?.copyWith(
                color: _amountColor(theme.colorScheme),
            );

        return ListTile(
            contentPadding: EdgeInsets.zero,
            dense: detailed,
            leading: detailed
                ? Icon(_icon)
                : Icon(_icon, color: _amountColor(theme.colorScheme)),
            title: Text(
                _title(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
                detailed ? detailedSubtitle : compactSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(_amountLabel, style: amountStyle),
            onTap: onTap,
        );
    }
}
