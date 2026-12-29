import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';

import 'repositories_providers.dart';

/// Режим темы приложения (PRD 7.6): тёмная по умолчанию, светлая —
/// по выбору пользователя. Значение сохраняется в настройках.
final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, AppThemeMode>(
        ThemeModeNotifier.new,
    );

class ThemeModeNotifier extends Notifier<AppThemeMode> {
    @override
    AppThemeMode build() {
        // Загружаем сохранённый выбор; по умолчанию — тёмная тема.
        ref.watch(settingsRepositoryProvider).getThemeMode().then((mode) {
            if (mode != state) state = mode;
        });
        return AppThemeMode.dark;
    }

    Future<void> set(AppThemeMode mode) async {
        state = mode;
        await ref.read(settingsRepositoryProvider).setThemeMode(mode);
    }
}
