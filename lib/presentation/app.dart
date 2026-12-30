import 'package:cupertino_ui/cupertino_ui.dart' as cupertino_ui;
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/theme.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/theme_mode_provider.dart';
import 'package:treasurer/presentation/shell/root_shell.dart';

/// Корневой виджет приложения: тема, локализация и стартовый экран.
class TreasurerApp extends ConsumerWidget {
    const TreasurerApp({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        // Режим темы из настроек; пока настройки не загрузились — тёмная.
        final savedMode = ref.watch(themeModeProvider).value;
        final themeMode = savedMode == AppThemeMode.light
            ? ThemeMode.light
            : ThemeMode.dark;

        return MaterialApp(
            title: 'Treasurer',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            locale: const Locale('ru'),
            localizationsDelegates: const [
                AppLocalizations.delegate,
                // material_ui: свои типы MaterialLocalizations для его виджетов.
                ...GlobalMaterialLocalizations.delegates,
                // flutter_localizations: Flutter-типизованный делегат — нужен
                // flutter-виджетам на ПУШНУТЫХ экранах (AppBar и пр.):
                // debugCheckHasMaterialLocalizations ищет именно его тип.
                // ignore: deprecated_member_use
                flutter_localizations.GlobalMaterialLocalizations.delegate,
                flutter_localizations.GlobalWidgetsLocalizations.delegate,
                // cupertino_ui: недепрекейтед источник Cupertino-локализаций.
                cupertino_ui.GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RootShell(),
        );
    }
}
