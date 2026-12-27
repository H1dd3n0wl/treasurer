import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

/// Показывает нижнюю панель быстрого ввода операции (PRD 7.3).
///
/// На этапе «Каркас» содержит только заглушку; реальная форма ввода
/// появится на этапе 5 (SPEC).
Future<void> showQuickAddSheet(BuildContext context) {
    return showModalBottomSheet<void>(
        context: context,
        builder: (BuildContext sheetContext) {
            final AppLocalizations l10n = AppLocalizations.of(sheetContext)!;
            return SafeArea(
                child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            Text(
                                l10n.quickAddTitle,
                                style:
                                    Theme.of(sheetContext).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(l10n.screenPlaceholder),
                        ],
                    ),
                ),
            );
        },
    );
}
