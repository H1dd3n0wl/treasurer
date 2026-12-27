import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../core/theme.dart';
import 'shell/root_shell.dart';

/// Корневой виджет приложения: тема, локализация и стартовый экран.
class TreasurerApp extends StatelessWidget {
    const TreasurerApp({super.key});

    @override
    Widget build(BuildContext context) {
        return MaterialApp(
            title: 'Treasurer',
            theme: AppTheme.dark,
            locale: const Locale('ru'),
            localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RootShell(),
        );
    }
}
