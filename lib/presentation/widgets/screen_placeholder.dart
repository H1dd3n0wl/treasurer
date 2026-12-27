import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

/// Временная заглушка экрана на этапе «Каркас» (SPEC этап 1).
/// Каждый реальный экран со временем заменит её собственной реализацией.
class ScreenPlaceholder extends StatelessWidget {
    const ScreenPlaceholder({super.key, required this.title});

    /// Заголовок экрана, показывается крупно по центру.
    final String title;

    @override
    Widget build(BuildContext context) {
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        return SafeArea(
            child: Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.screenPlaceholder),
                    ],
                ),
            ),
        );
    }
}
