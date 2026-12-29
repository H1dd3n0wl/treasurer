import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/theme.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'providers/theme_mode_provider.dart';
import 'shell/root_shell.dart';

/// Корневой виджет приложения: тема, локализация и стартовый экран.
class TreasurerApp extends ConsumerWidget {
    const TreasurerApp({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        // Режим темы из настроек; пока настройки не загрузились — тёмная.
        final themeMode = ref.watch(themeModeProvider) == AppThemeMode.light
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
                ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RootShell(),
        );
    }
}
