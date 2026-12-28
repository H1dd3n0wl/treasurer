import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/catalog_providers.dart';
import '../../providers/repositories_providers.dart';
import '../../providers/settings_provider.dart';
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

    /// Сохраняет новый порядок счетов (sortOrder = индекс) после
    /// перетаскивания (замечание владельца от 28.12). onReorderItem
    /// уже корректирует newIndex — поправка не нужна.
    Future<void> _reorder(
        BuildContext context,
        WidgetRef ref,
        List<Account> accounts,
        int oldIndex,
        int newIndex,
    ) async {
        final ids = accounts.map((a) => a.id).toList();
        final moved = ids.removeAt(oldIndex);
        ids.insert(newIndex, moved);

        final repository = ref.read(accountsRepositoryProvider);
        for (var i = 0; i < ids.length; i++) {
            final account = accounts.firstWhere((a) => a.id == ids[i]);
            if (account.sortOrder != i) {
                await repository.update(Account(
                    id: account.id,
                    name: account.name,
                    kind: account.kind,
                    icon: account.icon,
                    color: account.color,
                    initialBalanceMinor: account.initialBalanceMinor,
                    isArchived: account.isArchived,
                    sortOrder: i,
                    createdAtMs: account.createdAtMs,
                ));
            }
        }
        ref.invalidate(liveAccountsProvider);
        refreshAfterSettingsChange(ref);
    }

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
                data: (list) => Column(
                    children: [
                        Expanded(
                            // Порядок счетов меняется долгим нажатием
                            // и перетаскиванием (замечание владельца
                            // от 28.12); порядок сохраняется в БД.
                            child: ReorderableListView(
                                buildDefaultDragHandles: true,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 8),
                                children: [
                                    for (final account in list)
                                        ListTile(
                                            key: ValueKey(account.id),
                                            leading: Container(
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                    color: Color(account.color),
                                                    shape: BoxShape.circle,
                                                ),
                                            ),
                                            title: Text(account.name),
                                            subtitle: Text(
                                                _kindLabel(l10n, account.kind),
                                            ),
                                            onTap: () => showAccountDialog(
                                                context,
                                                ref,
                                                account: account,
                                            ),
                                        ),
                                ],
                                onReorderItem: (oldIndex, newIndex) =>
                                    _reorder(context, ref, list, oldIndex,
                                        newIndex),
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
