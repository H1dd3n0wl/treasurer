import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/catalog_providers.dart';
import 'package:treasurer/presentation/providers/dashboard_provider.dart';
import 'package:treasurer/presentation/widgets/accrual_label.dart';
import 'package:treasurer/presentation/providers/history_provider.dart';
import 'package:treasurer/presentation/providers/usecases_providers.dart';
import 'package:treasurer/presentation/quick_add/set_rate_dialog.dart';
import 'package:treasurer/presentation/widgets/toast.dart';

/// Главный экран (PRD 7.1): локальный баланс, норма, буфер, итоги
/// и последние операции.
class DashboardScreen extends ConsumerWidget {
    const DashboardScreen({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final dashboard = ref.watch(dashboardProvider);

        return dashboard.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        Text(l10n.dashboardLoadError),
                        const SizedBox(height: 8),
                        FilledButton(
                            onPressed: () => ref.invalidate(dashboardProvider),
                            child: Text(l10n.retry),
                        ),
                    ],
                ),
            ),
            data: (data) {
                final accounts =
                    ref.watch(liveAccountsProvider).value ?? const <Account>[];
                final accountNames = {
                    for (final account in accounts) account.id: account.name,
                };
                return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(dashboardProvider.notifier).refresh(),
                    child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        children: [
                            // Листающиеся карточки: локальный баланс +
                            // каждый счёт (замечание владельца от 28.12).
                            SizedBox(
                                height: 300,
                                child: _AccountsCarousel(
                                    data: data,
                                    accounts: accounts,
                                ),
                            ),
                            const SizedBox(height: 12),
                            _TotalsCard(data: data),
                            const SizedBox(height: 12),
                            _BufferCard(data: data),
                            const SizedBox(height: 20),
                            Text(
                                l10n.dashboardLastOperations,
                                style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            if (data.lastOperations.isEmpty)
                                Text(l10n.dashboardEmptyOperations)
                            else
                                for (final operation in data.lastOperations)
                                    _OperationTile(
                                        operation: operation,
                                        accountNames: accountNames,
                                    ),
                        ],
                    ),
                );
            },
        );
    }
}

class _BalanceCard extends ConsumerWidget {
    const _BalanceCard({required this.data});

    final DashboardData data;

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final balance = data.snapshot.localBalanceMinor;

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
                        const SizedBox(height: 4),
                        Text(
                            formatMinor(balance),
                            style: theme.textTheme.displaySmall?.copyWith(
                                color: balance < 0
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                            ),
                        ),
                        const SizedBox(height: 12),
                        if (data.rateMissing)
                            Row(
                                children: [
                                    Expanded(
                                        child: Text(
                                            l10n.dashboardSetRateHint,
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                                color: theme.colorScheme.error,
                                            ),
                                        ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.tonal(
                                        key: const Key('dashboard-set-rate'),
                                        onPressed: () => showSetRateDialog(context, ref),
                                        child: Text(l10n.dashboardSetRateAction),
                                    ),
                                ],
                            )
                        else
                            Row(
                                children: [
                                    Text(
                                        '${l10n.dashboardNormPerDay}:',
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                    ),
                                    const Spacer(),
                                    Text(
                                        '+${formatMinor(data.currentRate!.rateMinor)}',
                                        style: theme.textTheme.bodyLarge,
                                    ),
                                ],
                            ),
                        const Divider(),
                        Row(
                            children: [
                                Expanded(
                                    child: Text(
                                        l10n.budgetThreshold,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                            color: theme.colorScheme
                                                .onSurfaceVariant,
                                        ),
                                    ),
                                ),
                                Text(
                                    data.thresholdMinor == 0
                                        ? l10n.budgetNoMinusAllowed
                                        : formatMinor(-data.thresholdMinor),
                                    style: theme.textTheme.bodyLarge,
                                ),
                            ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                            children: [
                                Expanded(
                                    child: Text(
                                        l10n.budgetRemaining,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                            color: theme.colorScheme
                                                .onSurfaceVariant,
                                        ),
                                    ),
                                ),
                                Text(
                                    formatMinor(data.remainingToThresholdMinor),
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: data.isBelowThreshold
                                            ? theme.colorScheme.error
                                            : null,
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
                    ],
                ),
            ),
        );
    }
}

class _TotalsCard extends StatelessWidget {
    const _TotalsCard({required this.data});

    final DashboardData data;

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                    children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                    Text(
                                        l10n.dashboardTodayExpense,
                                        style: theme.textTheme.labelMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                    ),
                                    Text(
                                        '-${formatMinor(data.todayExpenseMinor)}',
                                        style: theme.textTheme.titleLarge,
                                    ),
                                ],
                            ),
                        ),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                    Text(
                                        l10n.dashboardMonthExpense,
                                        style: theme.textTheme.labelMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                    ),
                                    Text(
                                        '-${formatMinor(data.monthExpenseMinor)}',
                                        style: theme.textTheme.titleLarge,
                                    ),
                                ],
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}

class _BufferCard extends ConsumerWidget {
    const _BufferCard({required this.data});

    final DashboardData data;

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

        try {
            await ref.read(saveTransferProvider)(
                amountMinor: bufferBalance,
                fromAccountId: data.snapshot.bufferAccountId,
                toAccountId: data.snapshot.mainAccountId,
            );
            // Инвалидация ЖУРНАЛА тоже — иначе история показывает старое
            // (корень бага из замечания владельца от 28.12).
            ref.invalidate(dashboardProvider);
            ref.invalidate(operationsProvider);
        } on DomainException catch (error) {
            AppToast.show(error.message, error: true);
        }
    }

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final bufferBalance = data.snapshot.balanceOf(data.snapshot.bufferAccountId);

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                            l10n.dashboardBufferBalance,
                            style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                            ),
                        ),
                        Text(
                            formatMinor(bufferBalance),
                            style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        // Кнопка на отдельной строке — без переполнения
                        // на узких экранах (замечание с телефона).
                        Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonal(
                                onPressed: bufferBalance > 0
                                    ? () => _confirmCloseMinus(context, ref)
                                    : null,
                                child: Text(l10n.dashboardCloseMinus),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}

class _OperationTile extends StatelessWidget {
    const _OperationTile({
        required this.operation,
        required this.accountNames,
    });

    final TxOperation operation;
    final Map<String, String> accountNames;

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

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);

        // Перевод показывает ОБА счёта (замечание владельца от 28.12).
        final title = switch (operation.type) {
            OperationType.expense => l10n.opTypeExpense,
            OperationType.income => l10n.opTypeIncome,
            OperationType.transfer =>
                '${accountNames[operation.accountId] ?? '?'} → '
                    '${accountNames[operation.accountToId] ?? '?'}',
            OperationType.accrual => l10n.opTypeAccrual,
        };
        final amountLabel = switch (operation.type) {
            OperationType.expense => '-${formatMinor(operation.amountMinor)}',
            OperationType.income ||
            OperationType.accrual => '+${formatMinor(operation.amountMinor)}',
            OperationType.transfer => '~${formatMinor(operation.amountMinor)}',
        };
        // Начисление — с явным периодом (решение владельца от 29.12),
        // остальные — дата и комментарий.
        final subtitle = operation.type == OperationType.accrual
            ? accrualSubtitle(l10n, operation)
            : operation.note == null
                ? formatDayMonth(
                    DateTime.fromMillisecondsSinceEpoch(operation.dateMs),
                )
                : '${formatDayMonth(DateTime.fromMillisecondsSinceEpoch(operation.dateMs))} · ${operation.note}';

        return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(_icon, color: _amountColor(theme.colorScheme)),
            title: Text(title),
            subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text(
                amountLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                    color: _amountColor(theme.colorScheme),
                ),
            ),
        );
    }
}

/// Листающиеся карточки сверху дашборда (PRD 7.1): первая — локальный
/// баланс (он же счёт «Основной» — поэтому сам счёт в карусели НЕ
/// дублируется), дальше — остальные счета. Карусель зациклена
/// (PageView.builder с большим запасом страниц и переходом по модулю).
class _AccountsCarousel extends StatefulWidget {
    const _AccountsCarousel({required this.data, required this.accounts});

    final DashboardData data;
    final List<Account> accounts;

    @override
    State<_AccountsCarousel> createState() => _AccountsCarouselState();
}

class _AccountsCarouselState extends State<_AccountsCarousel> {
    /// Блоков по _pageCount: центр + запас в обе стороны. Держать небольшим —
    /// иначе накапливается погрешность float и падает debug-ассерт
    /// SliverFillViewport (случай из log.txt от 28.12).
    static const _loopBlocks = 20;

    /// Не-основные счета для карточек карусели — «Основной» уже показан
    /// первой карточкой (локальный баланс), дубль убран (замечание
    /// владельца от 28.12).
    List<Account> get _extraAccounts => widget.accounts
        .where((account) => account.kind != AccountKind.main)
        .toList();

    int get _pageCount => _extraAccounts.length + 1;
    int get _centerBlock => _loopBlocks ~/ 2;
    int get _centerStart => _centerBlock * _pageCount;

    late final PageController _controller = PageController(
        initialPage: _centerStart,
    );
    int _page = 0;
    bool _correcting = false;

    @override
    void initState() {
        super.initState();
        _controller.addListener(_keepNearCenter);
    }

    @override
    void dispose() {
        _controller.dispose();
        super.dispose();
    }

    /// Тихий перескок на эквивалентную страницу возле центра, когда
    /// пользователь ушёл дальше одного полного круга. Выполняется только
    /// когда прокрутка остановилась; погрешность остаётся ничтожной.
    void _keepNearCenter() {
        if (_correcting || _pageCount <= 0) return;
        final position = _controller.position;
        final extent = position.viewportDimension;
        if (extent <= 0) return;
        if (position.isScrollingNotifier.value) return; // ждём остановку

        final page = position.pixels / extent;
        final block = (page ~/ _pageCount).floor();
        if ((block - _centerBlock).abs() < 1) return;

        final logical = (page - _centerStart) % _pageCount;
        _correcting = true;
        _controller.jumpTo((_centerStart + logical) * extent);
        _correcting = false;
    }

    @override
    Widget build(BuildContext context) {
        final pages = <Widget>[
            _BalanceCard(data: widget.data),
            for (final account in _extraAccounts)
                _AccountCard(
                    account: account,
                    balanceMinor: widget.data.snapshot.balanceOf(account.id),
                ),
        ];

        return Column(
            children: [
                SizedBox(
                    height: 280,
                    child: PageView.builder(
                        controller: _controller,
                        itemCount: _loopBlocks * _pageCount,
                        onPageChanged: (rawIndex) =>
                            setState(() => _page = rawIndex % _pageCount),
                        itemBuilder: (context, rawIndex) =>
                            pages[rawIndex % _pageCount],
                    ),
                ),
                const SizedBox(height: 8),
                Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        for (var i = 0; i < _pageCount; i++)
                            Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                width: _page == i ? 16 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                    color: _page == i
                                        ? Theme.of(context)
                                            .colorScheme
                                            .primary
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                            .withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(3),
                                ),
                            ),
                    ],
                ),
            ],
        );
    }
}

/// Карточка одного счёта в карусели.
class _AccountCard extends StatelessWidget {
    const _AccountCard({required this.account, required this.balanceMinor});

    final Account account;
    final int balanceMinor;

    String _kindLabel(AppLocalizations l10n) => switch (account.kind) {
        AccountKind.main => l10n.accountKindMain,
        AccountKind.buffer => l10n.accountKindBuffer,
        AccountKind.regular => l10n.accountKindRegular,
    };

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final negative = balanceMinor < 0;

        return Card(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Row(
                            children: [
                                Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                        color: Color(account.color),
                                        shape: BoxShape.circle,
                                    ),
                                ),
                                const SizedBox(width: 8),
                                // Имя с многоточием: длинные названия
                                // не ломают карточку.
                                Expanded(
                                    child: Text(
                                        account.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                        ),
                                    ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                    _kindLabel(l10n),
                                    style: theme.textTheme.labelSmall,
                                ),
                            ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                            formatMinor(balanceMinor),
                            style: theme.textTheme.displaySmall?.copyWith(
                                color: negative
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}
