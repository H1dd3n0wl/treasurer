import 'package:treasurer/domain/entities/app_theme_mode.dart';

/// Доступ к настройкам приложения (key-value, типизированный доступ).
/// Реализация поверх drift — этап 4 (SPEC 5).
abstract interface class SettingsRepository {
    /// Допустимый минус (копейки, ≥ 0 — величина порога ниже нуля);
    /// по умолчанию 0 («минус недопустим»), PRD 5.5.
    Future<int> getNegativeThresholdMinor();
    Future<void> setNegativeThresholdMinor(int valueMinor);

    /// Включены ли уведомления; по умолчанию true (PRD 6.4).
    Future<bool> getNotificationsEnabled();
    Future<void> setNotificationsEnabled(bool value);

    /// День последнего показанного предупреждения о минусе — чтобы
    /// напоминать не чаще раза в сутки (PRD 5.5); null — не показывали.
    Future<DateTime?> getLastNegativeAlertDay();
    Future<void> setLastNegativeAlertDay(DateTime day);

    /// Дата начала начислений дневной нормы (решение владельца от 28.12);
    /// null — дата первого запуска приложения.
    Future<DateTime?> getAccrualStartDate();
    Future<void> setAccrualStartDate(DateTime date);

    /// Режим темы: тёмная (по умолчанию) или светлая (PRD 7.6).
    Future<AppThemeMode> getThemeMode();
    Future<void> setThemeMode(AppThemeMode mode);
}
