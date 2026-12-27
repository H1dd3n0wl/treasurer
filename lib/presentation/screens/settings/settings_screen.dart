import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/repositories_providers.dart';
import '../../providers/settings_provider.dart';
import '../../settings/settings_dialogs.dart';
import '../../quick_add/set_rate_dialog.dart';

/// Экран «Настройки» (PRD 7.6): норма, порог, уведомления, счета,
/// категории. Экспорт CSV/JSON добавляется на этапе 6 (SPEC).
class SettingsScreen extends ConsumerWidget {
    const SettingsScreen({super.key});

    String _kindLabel(AppLocalizations l10n, AccountKind kind) =>
        switch (kind) {
            AccountKind.main => l10n.accountKindMain,
            AccountKind.buffer => l10n.accountKindBuffer,
            AccountKind.regular => l10n.accountKindRegular,
        };

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final settings = ref.watch(settingsDataProvider);

        return settings.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        Text(l10n.dashboardLoadError),
                        const SizedBox(height: 8),
                        FilledButton(
                            onPressed: () =>
                                ref.invalidate(settingsDataProvider),
                            child: Text(l10n.retry),
                        ),
                    ],
                ),
            ),
            data: (data) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                    Card(
                        child: Column(
                            children: [
                                Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        0,
                                    ),
                                    child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                            l10n.settingsNormSection,
                                            style: theme.textTheme.titleMedium,
                                        ),
                                    ),
                                ),
                                ListTile(
                                    title: Text(l10n.settingsDailyNorm),
                                    trailing: data.currentRate == null
                                        ? null
                                        : Text(
                                            '+${formatMinor(data.currentRate!.rateMinor)}',
                                        ),
                                    onTap: () => showSetRateDialog(
                                        context,
                                        ref,
                                        currentRateMinor:
                                            data.currentRate?.rateMinor,
                                    ),
                                ),
                                ListTile(
                                    title: Text(l10n.settingsThreshold),
                                    trailing: Text(
                                        data.thresholdMinor == 0
                                            ? l10n.budgetNoMinusAllowed
                                            : formatMinor(
                                                -data.thresholdMinor,
                                            ),
                                    ),
                                    onTap: () =>
                                        showThresholdDialog(context, ref),
                                ),
                                SwitchListTile(
                                    title: Text(l10n.settingsNotifications),
                                    value: data.notificationsEnabled,
                                    onChanged: (value) async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        await ref
                                            .read(settingsRepositoryProvider)
                                            .setNotificationsEnabled(value);
                                        refreshAfterSettingsChange(ref);
                                        messenger.showSnackBar(
                                            SnackBar(
                                                content:
                                                    Text(l10n.snackbarSaved),
                                            ),
                                        );
                                    },
                                ),
                            ],
                        ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                        child: Column(
                            children: [
                                Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        0,
                                    ),
                                    child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                            l10n.settingsAccountsSection,
                                            style: theme.textTheme.titleMedium,
                                        ),
                                    ),
                                ),
                                for (final account in data.accounts)
                                    ListTile(
                                        leading:
                                            Icon(_kindIcon(account.kind)),
                                        title: Text(
                                            account.isArchived
                                                ? '${account.name} (${l10n.archivedMark})'
                                                : account.name,
                                        ),
                                        subtitle: Text(
                                            _kindLabel(l10n, account.kind),
                                        ),
                                        onTap: () =>
                                            showAccountDialog(context, ref, account: account),
                                    ),
                                ListTile(
                                    leading: const Icon(Icons.add),
                                    title: Text(l10n.settingsAddAccount),
                                    onTap: () =>
                                        showAccountDialog(context, ref),
                                ),
                            ],
                        ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                        child: Column(
                            children: [
                                Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        0,
                                    ),
                                    child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                            l10n.settingsCategoriesSection,
                                            style: theme.textTheme.titleMedium,
                                        ),
                                    ),
                                ),
                                for (final category in data.categories)
                                    ListTile(
                                        leading: Container(
                                            width: 14,
                                            height: 14,
                                            decoration: BoxDecoration(
                                                color: Color(category.color),
                                                shape: BoxShape.circle,
                                            ),
                                        ),
                                        title: Text(
                                            category.isHidden
                                                ? '${category.name} (${l10n.categoryHiddenMark})'
                                                : category.name,
                                        ),
                                        onTap: () => showCategoryDialog(
                                            context,
                                            ref,
                                            category: category,
                                        ),
                                    ),
                                ListTile(
                                    leading: const Icon(Icons.add),
                                    title: Text(l10n.settingsAddCategory),
                                    onTap: () =>
                                        showCategoryDialog(context, ref),
                                ),
                            ],
                        ),
                    ),
                ],
            ),
        );
    }

    IconData _kindIcon(AccountKind kind) => switch (kind) {
        AccountKind.main => Icons.account_balance_wallet,
        AccountKind.buffer => Icons.savings,
        AccountKind.regular => Icons.credit_card,
    };
}
