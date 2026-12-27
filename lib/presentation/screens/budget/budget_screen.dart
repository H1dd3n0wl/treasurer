import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../widgets/screen_placeholder.dart';

/// Контроль локального баланса: норма, порог минуса, буфер (PRD 7.4).
/// Сейчас — заглушка этапа «Каркас»; реальная реализация на этапе 5 (SPEC).
class BudgetScreen extends StatelessWidget {
    const BudgetScreen({super.key});

    @override
    Widget build(BuildContext context) {
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        return ScreenPlaceholder(title: l10n.tabBudget);
    }
}
