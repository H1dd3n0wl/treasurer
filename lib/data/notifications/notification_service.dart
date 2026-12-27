import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:treasurer/core/utils/money.dart';

/// Обёртка над системными уведомлениями Android (SPEC 9).
/// Синглтон: инициализация выполняется один раз в main() после старта UI,
/// ошибки не блокируют запуск приложения.
class NotificationService {
    static final NotificationService instance = NotificationService._();

    NotificationService._();

    final _plugin = FlutterLocalNotificationsPlugin();
    static const _channelId = 'threshold_alerts';
    static const _channelName = 'Допустимый минус';
    static const _notificationId = 1;

    Future<void> init() async {
        // Часовой пояс — для планирования уведомлений в будущих версиях.
        tzdata.initializeTimeZones();
        try {
            final timezone = await FlutterTimezone.getLocalTimezone();
            tz.setLocalLocation(tz.getLocation(timezone.identifier));
        } catch (_) {
            // Часовой пояс не критичен для немедленных уведомлений.
        }

        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        await _plugin.initialize(
            settings: const InitializationSettings(android: androidInit),
        );

        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.createNotificationChannel(
            const AndroidNotificationChannel(
                _channelId,
                _channelName,
                description:
                    'Предупреждения при уходе локального баланса ниже порога',
                importance: Importance.defaultImportance,
            ),
        );
        // Разрешение на уведомления (Android 13+), PRD 6.4.
        await androidImpl?.requestNotificationsPermission();
    }

    /// Уведомление о пересечении допустимого минуса (PRD 5.5).
    Future<void> showBalanceAlert(int balanceMinor) async {
        await _plugin.show(
            id: _notificationId,
            title: 'Локальный баланс ниже допустимого минуса',
            body: 'Текущий баланс: ${formatMinor(balanceMinor)}',
            notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                    _channelId,
                    _channelName,
                    channelDescription:
                        'Предупреждения при уходе локального баланса ниже порога',
                    importance: Importance.defaultImportance,
                    priority: Priority.defaultPriority,
                ),
            ),
        );
    }
}
