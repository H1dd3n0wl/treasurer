import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/catalog_providers.dart';
import 'package:treasurer/presentation/settings/settings_dialogs.dart';

/// Подэкран «Счета»: список с перетаскиванием (порядок сохраняется),
/// добавление, переименование/цвет, удаление (PRD 6.2).
/// Основной и буферный счёт удалить нельзя.
///
/// Состояние списка — accountsOrderProvider; экран только отображает
/// и вызывает методы нотификатора.
class AccountsScreen extends ConsumerWidget {
    const AccountsScreen({super.key});

    String _kindLabel(AppLocalizations l10n, AccountKind kind) => switch (kind) {
        AccountKind.main => l10n.accountKindMain,
        AccountKind.buffer => l10n.accountKindBuffer,
        AccountKind.regular => l10n.accountKindRegular,
    };

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final orderAsync = ref.watch(accountsOrderProvider);

        return Scaffold(
            // Клавиатура не сжимает подэкран: диалог с вводом всегда
            // поверх, а сжатие тела вызывало overflow-полосы на устройстве
            // (замечание владельца от 28.12).
            resizeToAvoidBottomInset: false,
            appBar: AppBar(title: Text(l10n.settingsAccountsSection)),
            body: orderAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            Text(l10n.dashboardLoadError),
                            const SizedBox(height: 8),
                            FilledButton(
                                onPressed: () =>
                                    ref.invalidate(accountsOrderProvider),
                                child: Text(l10n.retry),
                            ),
                        ],
                    ),
                ),
                data: (order) => SingleChildScrollView(
                    // Весь контент в прокрутке: overflow невозможен
                    // ни с клавиатурой, ни с длинным списком (28.12).
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                        children: [
                            // Подсказка сверху: всегда видна и не уползает
                            // под системную панель (замечание владельца
                            // от 28.12).
                            Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                        l10n.accountsDeleteHint,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                            color: theme.colorScheme
                                                .onSurfaceVariant,
                                        ),
                                    ),
                                ),
                            ),
                            // Порядок счетов меняется долгим нажатием
                            // и перетаскиванием (замечание владельца
                            // от 28.12); порядок сохраняется в БД.
                            ReorderableListView(
                                shrinkWrap: true,
                                buildDefaultDragHandles: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                children: [
                                    for (final account in order)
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
                                            onTap: () async {
                                                await showAccountDialog(
                                                    context,
                                                    ref,
                                                    account: account,
                                                );
                                                // Счёт пропадает из списка
                                                // сразу после удаления/правки
                                                // (замечание владельца
                                                // от 28.12).
                                                await ref
                                                    .read(accountsOrderProvider
                                                        .notifier)
                                                    .reload();
                                            },
                                        ),
                                ],
                                onReorderItem: (oldIndex, newIndex) => ref
                                    .read(accountsOrderProvider.notifier)
                                    .reorder(oldIndex, newIndex),
                            ),
                            // Кнопка сразу под счетами
                            // (замечание владельца от 29.12).
                            ListTile(
                                leading: const Icon(Icons.add),
                                title: Text(l10n.settingsAddAccount),
                                onTap: () async {
                                    await showAccountDialog(context, ref);
                                    await ref
                                        .read(accountsOrderProvider.notifier)
                                        .reload();
                                },
                            ),
                        ],
                    ),
                ),
            ),
        );
    }
}
