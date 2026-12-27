import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/repositories/balance_repository.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';
import 'package:treasurer/domain/repositories/threshold_alert_sender.dart';

/// Проверка пересечения допустимого минуса (PRD 5.5, SPEC 4.3).
///
/// Точка вызова: после генерации начислений (загрузка дашборда) и после
/// каждой операции записи в журнал. Правила:
/// - проверяется только при включённых уведомлениях;
/// - уведомление — когда локальный баланс НИЖЕ порога
///   (порог 0 означает «минус недопустим»: любое отрицательное значение);
/// - не чаще одного раза в сутки (день последнего показа хранится
///   в настройках);
/// - ошибка отправки не помечает день — попытка повторится при следующей
///   проверке.
class CheckThresholdAlert {
    CheckThresholdAlert({
        required BalanceRepository balanceRepository,
        required SettingsRepository settingsRepository,
        required ThresholdAlertSender alertSender,
    })  : _balance = balanceRepository,
          _settings = settingsRepository,
          _sender = alertSender;

    final BalanceRepository _balance;
    final SettingsRepository _settings;
    final ThresholdAlertSender _sender;

    Future<void> call() async {
        if (!await _settings.getNotificationsEnabled()) return;

        final threshold = await _settings.getNegativeThresholdMinor();
        final snapshot = await _balance.snapshot();
        final balance = snapshot.localBalanceMinor;
        if (balance >= -threshold) return;

        final today = localMidnight(DateTime.now());
        final lastAlertDay = await _settings.getLastNegativeAlertDay();
        if (lastAlertDay != null && !lastAlertDay.isBefore(today)) return;

        try {
            await _sender.sendBalanceAlert(balance);
        } catch (_) {
            // Уведомления вспомогательны: ошибка отправки не помечает день.
            return;
        }
        await _settings.setLastNegativeAlertDay(today);
    }
}
