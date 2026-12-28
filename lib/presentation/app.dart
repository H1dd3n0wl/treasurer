import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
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
                // material_ui: свои типы MaterialLocalizations для его виджетов.
                ...GlobalMaterialLocalizations.delegates,
                // flutter_localizations: Flutter-типизованный делегат — нужен
                // flutter-виджетам (AppBar на пушнутых экранах и пр.) для
                // debugCheckHasMaterialLocalizations (material_ui v2).
                // ignore: deprecated_member_use
                flutter_localizations.GlobalMaterialLocalizations.delegate,
                flutter_localizations.GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RootShell(),
        );
    }
}
