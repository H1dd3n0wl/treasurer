import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/data/notifications/threshold_alert_sender_impl.dart';

/// Отправитель системных уведомлений (SPEC 9). В тестах подменяется
/// fake-отправителем.
final thresholdAlertSenderProvider = Provider(
    (ref) => DriftThresholdAlertSender.instance,
);
