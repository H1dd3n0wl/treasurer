import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';

/// Установить допустимый минус (PRD 5.5): порог, ниже которого локальный
/// баланс опускаться не следует. 0 — минус недопустим.
class SetNegativeThreshold {
    SetNegativeThreshold({required SettingsRepository settingsRepository})
        : _settings = settingsRepository;

    final SettingsRepository _settings;

    Future<void> call({required int thresholdMinor}) async {
        if (thresholdMinor < 0) {
            throw const DomainException('Порог не может быть отрицательным числом');
        }
        await _settings.setNegativeThresholdMinor(thresholdMinor);
    }
}
