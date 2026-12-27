import 'package:treasurer/data/notifications/notification_service.dart';
import 'package:treasurer/domain/repositories/threshold_alert_sender.dart';

/// Реализация отправителя уведомлений поверх системного плагина.
/// Ошибки не пробрасываются наружу — их гасит usecase.
class DriftThresholdAlertSender implements ThresholdAlertSender {
    const DriftThresholdAlertSender();

    static final DriftThresholdAlertSender instance =
        const DriftThresholdAlertSender();

    @override
    Future<void> sendBalanceAlert(int balanceMinor) =>
        NotificationService.instance.showBalanceAlert(balanceMinor);
}
