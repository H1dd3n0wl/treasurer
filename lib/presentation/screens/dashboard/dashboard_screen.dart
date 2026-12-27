import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../widgets/screen_placeholder.dart';

/// Главный экран: локальный баланс, норма, буфер и последние операции (PRD 7.1).
/// Сейчас — заглушка этапа «Каркас»; реальная реализация на этапе 5 (SPEC).
class DashboardScreen extends StatelessWidget {
    const DashboardScreen({super.key});

    @override
    Widget build(BuildContext context) {
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        return ScreenPlaceholder(title: l10n.tabDashboard);
    }
}
