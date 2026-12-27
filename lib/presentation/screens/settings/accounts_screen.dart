import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/catalog_providers.dart';
import '../../settings/settings_dialogs.dart';

/// Подэкран «Счета»: список, добавление, переименование/цвет, удаление
/// (PRD 6.2). Основной и буферный счёт удалить нельзя.
class AccountsScreen extends ConsumerWidget {
    const AccountsScreen({super.key});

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
        final accounts = ref.watch(liveAccountsProvider);

        return Scaffold(
            appBar: AppBar(title: Text(l10n.settingsAccountsSection)),
            body: accounts.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            Text(l10n.dashboardLoadError),
                            const SizedBox(height: 8),
                            FilledButton(
                                onPressed: () =>
                                    ref.invalidate(liveAccountsProvider),
                                child: Text(l10n.retry),
                            ),
                        ],
                    ),
                ),
                data: (list) => ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                        for (final account in list)
                            ListTile(
                                leading: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                        color: Color(account.color),
                                        shape: BoxShape.circle,
                                    ),
                                ),
                                title: Text(account.name),
                                subtitle: Text(_kindLabel(l10n, account.kind)),
                                onTap: () => showAccountDialog(
                                    context,
                                    ref,
                                    account: account,
                                ),
                            ),
                        ListTile(
                            leading: const Icon(Icons.add),
                            title: Text(l10n.settingsAddAccount),
                            onTap: () => showAccountDialog(context, ref),
                        ),
                        Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                                l10n.accountsDeleteHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                ),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}
