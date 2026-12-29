import 'package:material_ui/material_ui.dart';

/// Тема оформления приложения.
///
/// По умолчанию — тёмная (PRD 8); доступна светлая (переключатель
/// в «Настройках приложения», PRD 7.6). Детальный визуальный стиль
/// уточняется позже (SPEC 8).
final class AppTheme {
    AppTheme._();

    /// Базовый цвет, из которого Material 3 строит всю палитру.
    static const Color _seedColor = Color(0xFF3FA98E);

    /// Тёмная тема приложения.
    static ThemeData get dark {
        final ColorScheme colorScheme = ColorScheme.fromSeed(
            seedColor: _seedColor,
            brightness: Brightness.dark,
        );
        return _build(colorScheme);
    }

    /// Светлая тема приложения.
    static ThemeData get light {
        final ColorScheme colorScheme = ColorScheme.fromSeed(
            seedColor: _seedColor,
            brightness: Brightness.light,
        );
        return _build(colorScheme);
    }

    static ThemeData _build(ColorScheme colorScheme) => ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: colorScheme.surface,
    );
}
