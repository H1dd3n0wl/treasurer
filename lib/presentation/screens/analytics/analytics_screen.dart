import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../widgets/screen_placeholder.dart';

/// Аналитика: диаграммы по категориям, месяцам и периодам (PRD 7.5).
/// Сейчас — заглушка этапа «Каркас»; реальная реализация на этапе 5 (SPEC).
class AnalyticsScreen extends StatelessWidget {
    const AnalyticsScreen({super.key});

    @override
    Widget build(BuildContext context) {
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        return ScreenPlaceholder(title: l10n.tabAnalytics);
    }
}
