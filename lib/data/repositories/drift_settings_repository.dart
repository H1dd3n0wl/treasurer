import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';

import 'package:treasurer/data/database/app_database.dart';

/// Реализация SettingsRepository поверх key-value таблицы (SPEC 5).
/// Значения хранятся строками; здесь — типизация и значения по умолчанию.
class DriftSettingsRepository implements SettingsRepository {
    DriftSettingsRepository(this._db);

    final AppDatabase _db;

    /// Ключи настроек — публичные: используются также бэкап-репозиторием
    /// (полный сброс, SPEC 8).
    static const keyNegativeThreshold = 'negativeThreshold';
    static const keyNotificationsEnabled = 'notificationsEnabled';
    static const _keyLastNegativeAlertDay = 'lastNegativeAlertDay';
    static const _keyAccrualStartDate = 'accrualStartDate';
    static const _keyThemeMode = 'themeMode';

    @override
    Future<int> getNegativeThresholdMinor() async {
        final raw = await _db.settingsDao.getValue(
            DriftSettingsRepository.keyNegativeThreshold,
        );
        if (raw == null) return 0;
        return int.tryParse(raw) ?? 0;
    }

    @override
    Future<void> setNegativeThresholdMinor(int valueMinor) =>
            _db.settingsDao.setValue(
                DriftSettingsRepository.keyNegativeThreshold,
                valueMinor.toString(),
            );

    @override
    Future<bool> getNotificationsEnabled() async {
        final raw = await _db.settingsDao.getValue(
            DriftSettingsRepository.keyNotificationsEnabled,
        );
        if (raw == null) return true;
        return raw == 'true';
    }

    @override
    Future<void> setNotificationsEnabled(bool value) => _db.settingsDao.setValue(
        DriftSettingsRepository.keyNotificationsEnabled,
        value ? 'true' : 'false',
    );

    @override
    Future<DateTime?> getLastNegativeAlertDay() async {
        final raw = await _db.settingsDao.getValue(_keyLastNegativeAlertDay);
        final ms = raw == null ? null : int.tryParse(raw);
        if (ms == null) return null;
        return localMidnight(DateTime.fromMillisecondsSinceEpoch(ms));
    }

    @override
    Future<void> setLastNegativeAlertDay(DateTime day) => _db.settingsDao
            .setValue(_keyLastNegativeAlertDay, localMidnightMs(day).toString());

    @override
    Future<DateTime?> getAccrualStartDate() async {
        final raw = await _db.settingsDao.getValue(_keyAccrualStartDate);
        final ms = raw == null ? null : int.tryParse(raw);
        if (ms == null) return null;
        return localMidnight(DateTime.fromMillisecondsSinceEpoch(ms));
    }

    @override
    Future<void> setAccrualStartDate(DateTime date) => _db.settingsDao.setValue(
        _keyAccrualStartDate,
        localMidnightMs(date).toString(),
    );

    @override
    Future<AppThemeMode> getThemeMode() async {
        final raw = await _db.settingsDao.getValue(_keyThemeMode);
        if (raw == AppThemeMode.light.name) return AppThemeMode.light;
        return AppThemeMode.dark;
    }

    @override
    Future<void> setThemeMode(AppThemeMode mode) =>
            _db.settingsDao.setValue(_keyThemeMode, mode.name);
}
