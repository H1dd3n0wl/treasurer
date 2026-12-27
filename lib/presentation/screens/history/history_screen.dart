import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../widgets/screen_placeholder.dart';

/// История операций с фильтрами и группировкой по дням (PRD 7.2).
/// Сейчас — заглушка этапа «Каркас»; реальная реализация на этапе 5 (SPEC).
class HistoryScreen extends StatelessWidget {
    const HistoryScreen({super.key});

    @override
    Widget build(BuildContext context) {
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        return ScreenPlaceholder(title: l10n.tabHistory);
    }
}
