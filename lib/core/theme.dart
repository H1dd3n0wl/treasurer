import 'package:material_ui/material_ui.dart';

/// Тема оформления приложения.
///
/// В MVP — единственная тёмная тема (PRD раздел 8).
/// Детальный визуальный стиль будет уточняться позже (SPEC этап 8).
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
        return ThemeData(
            useMaterial3: true,
            colorScheme: colorScheme,
            scaffoldBackgroundColor: colorScheme.surface,
        );
    }
}
