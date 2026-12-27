// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Treasurer';

  @override
  String get tabDashboard => 'Дашборд';

  @override
  String get tabHistory => 'История';

  @override
  String get tabAnalytics => 'Аналитика';

  @override
  String get tabBudget => 'Бюджет';

  @override
  String get tabSettings => 'Настройки';

  @override
  String get quickAddTitle => 'Быстрый ввод';

  @override
  String get fabTooltipAdd => 'Добавить операцию';

  @override
  String get screenPlaceholder => 'Экран в разработке';
}
