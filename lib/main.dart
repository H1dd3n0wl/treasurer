import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/data/notifications/notification_service.dart';

import 'package:treasurer/presentation/app.dart';

Future<void> main() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Прозрачные системные панели: на Android 15+ (targetSdk 35+) система
    // рисует серую подложку под 3-кнопочной навигацией, если приложение
    // не запросило прозрачность (замечание владельца от 28.12).
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.light,
    ));

    runApp(const ProviderScope(child: TreasurerApp()));

    // Уведомления инициализируются после старта UI; ошибки (например,
    // на устройствах без поддержки) не блокируют запуск (SPEC 9).
    try {
        await NotificationService.instance.init();
    } catch (_) {}
}
