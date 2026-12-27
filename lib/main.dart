import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/data/notifications/notification_service.dart';

import 'presentation/app.dart';

Future<void> main() async {
    WidgetsFlutterBinding.ensureInitialized();
    runApp(const ProviderScope(child: TreasurerApp()));

    // Уведомления инициализируются после старта UI; ошибки (например,
    // на устройствах без поддержки) не блокируют запуск (SPEC 9).
    try {
        await NotificationService.instance.init();
    } catch (_) {}
}
