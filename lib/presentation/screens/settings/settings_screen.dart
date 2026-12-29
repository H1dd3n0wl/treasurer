import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/screens/settings/accounts_screen.dart';
import 'package:treasurer/presentation/screens/settings/application_settings_screen.dart';
import 'package:treasurer/presentation/screens/settings/categories_screen.dart';

/// Экран «Настройки» — меню из трёх подэкранов (PRD 7.6; разграничение
/// по решению владельца от 28.12): приложение / счета / категории.
class SettingsScreen extends ConsumerWidget {
    const SettingsScreen({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;

        return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
                ListTile(
                    leading: const Icon(Icons.tune),
                    title: Text(l10n.settingsAppSection),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const ApplicationSettingsScreen(),
                        ),
                    ),
                ),
                ListTile(
                    leading: const Icon(Icons.account_balance_wallet),
                    title: Text(l10n.settingsAccountsSection),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const AccountsScreen(),
                        ),
                    ),
                ),
                ListTile(
                    leading: const Icon(Icons.category),
                    title: Text(l10n.settingsCategoriesSection),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const CategoriesScreen(),
                        ),
                    ),
                ),
            ],
        );
    }
}
