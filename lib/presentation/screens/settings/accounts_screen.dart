import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/catalog_providers.dart';
import '../../providers/repositories_providers.dart';
import '../../providers/settings_provider.dart';
import '../../settings/settings_dialogs.dart';

/// Подэкран «Счета»: список с перетаскиванием (порядок сохраняется),
/// добавление, переименование/цвет, удаление (PRD 6.2).
/// Основной и буферный счёт удалить нельзя.
class AccountsScreen extends ConsumerStatefulWidget {
    const AccountsScreen({super.key});

    @override
    ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
    /// Локальный порядок — мгновенно отражает перетаскивание.
    /// Persist (запись sortOrder в БД) происходит ПОСЛЕ завершения
    /// перетаскивания, в [_persistOrder] — чтобы не грузить UI (замечание
    /// владельца о подтормаживаниях от 28.12).
    List<Account>? _order;

    @override
    void initState() {
        super.initState();
        // Начальный порядок из репозитория.
        WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
    }

    Future<void> _reload() async {
        final accounts = await ref.read(accountsRepositoryProvider).getAllLive();
        if (mounted) setState(() => _order = accounts);
    }

    Future<void> _persistOrder(List<Account> accounts) async {
        final repository = ref.read(accountsRepositoryProvider);
        for (var i = 0; i < accounts.length; i++) {
            final account = accounts[i];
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

    Future<void> _reorder(int oldIndex, int newIndex) async {
        final order = _order;
        if (order == null) return;
        // onReorderItem (новый API) отдаёт УЖЕ скорректированный newIndex —
        // классическая поправка newIndex -= 1 здесь НЕ нужна (и вызывала
        // «перескок» при перетаскивании вниз).
        if (oldIndex == newIndex) return;

        final reordered = [...order];
        final moved = reordered.removeAt(oldIndex);
        reordered.insert(newIndex, moved);

        setState(() => _order = reordered);
        await _persistOrder(reordered);
    }

    String _kindLabel(AppLocalizations l10n, AccountKind kind) => switch (kind) {
        AccountKind.main => l10n.accountKindMain,
        AccountKind.buffer => l10n.accountKindBuffer,
        AccountKind.regular => l10n.accountKindRegular,
    };

    @override
    Widget build(BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final order = _order;

        return Scaffold(
            appBar: AppBar(title: Text(l10n.settingsAccountsSection)),
            body: order == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                        // Подсказка сверху: всегда видна и не уползает
                        // под системную панель (замечание владельца от 28.12).
                        Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                    l10n.accountsDeleteHint,
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(
                                        color: theme
                                            .colorScheme.onSurfaceVariant,
                                    ),
                                ),
                            ),
                        ),
                        // SafeArea: кнопка добавления не должна уходить
                        // под системную панель жестов.
                        SafeArea(
                            top: false,
                            child: SingleChildScrollView(
                                child: Column(
                                    children: [
                                        ReorderableListView(
                                            shrinkWrap: true,
                                            buildDefaultDragHandles: true,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            padding: const EdgeInsets
                                                .fromLTRB(16, 0, 16, 8),
                                            children: [
                                                for (final account in order)
                                                    ListTile(
                                                        key: ValueKey(
                                                            account.id,
                                                        ),
                                                        leading: Container(
                                                            width: 22,
                                                            height: 22,
                                                            decoration:
                                                                BoxDecoration(
                                                                color: Color(
                                                                    account.color,
                                                                ),
                                                                shape: BoxShape
                                                                    .circle,
                                                            ),
                                                        ),
                                                        title: Text(
                                                            account.name,
                                                        ),
                                                        subtitle: Text(
                                                            _kindLabel(
                                                                l10n,
                                                                account.kind,
                                                            ),
                                                        ),
                                                        onTap: () async {
                                                            await showAccountDialog(
                                                                context,
                                                                ref,
                                                                account:
                                                                    account,
                                                            );
                                                            // Счёт пропадает
                                                            // из списка сразу
                                                            // (замечание
                                                            // владельца
                                                            // от 28.12).
                                                            await _reload();
                                                        },
                                                    ),
                                            ],
                                            onReorderItem: (oldIndex,
                                                newIndex) async {
                                                await _reorder(
                                                    oldIndex,
                                                    newIndex,
                                                );
                                            },
                                        ),
                                        // Кнопка сразу под счетами
                                        // (замечание владельца от 29.12).
                                        ListTile(
                                            leading: const Icon(Icons.add),
                                            title: Text(
                                                l10n.settingsAddAccount,
                                            ),
                                            onTap: () async {
                                                await showAccountDialog(
                                                    context,
                                                    ref,
                                                );
                                                await _reload();
                                            },
                                        ),
                                    ],
                                ),
                            ),
                        ),
                    ],
                ),
        );
    }
}
