import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../widgets/screen_placeholder.dart';

/// Настройки: норма, порог, счета, категории, экспорт (PRD 7.6).
/// Сейчас — заглушка этапа «Каркас»; реальная реализация на этапе 5 (SPEC).
class SettingsScreen extends StatelessWidget {
    const SettingsScreen({super.key});

    @override
    Widget build(BuildContext context) {
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        return ScreenPlaceholder(title: l10n.tabSettings);
    }
}
