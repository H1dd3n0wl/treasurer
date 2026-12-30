import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/app_theme_mode.dart';

import 'repositories_providers.dart';

/// Режим темы приложения (PRD 7.6): тёмная по умолчанию, светлая —
/// по выбору пользователя. Значение сохраняется в настройках.
final themeModeProvider =
    AsyncNotifierProvider<ThemeModeNotifier, AppThemeMode>(
        ThemeModeNotifier.new,
    );

class ThemeModeNotifier extends AsyncNotifier<AppThemeMode> {
    @override
    Future<AppThemeMode> build() =>
        ref.watch(settingsRepositoryProvider).getThemeMode();

    Future<void> set(AppThemeMode mode) async {
        state = AsyncData(mode);
        await ref.read(settingsRepositoryProvider).setThemeMode(mode);
    }
}
