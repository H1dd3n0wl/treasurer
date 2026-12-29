import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';

import 'package:treasurer/presentation/providers/catalog_providers.dart';
import 'package:treasurer/presentation/providers/dashboard_provider.dart';
import 'package:treasurer/presentation/providers/history_provider.dart';
import 'package:treasurer/presentation/providers/repositories_providers.dart';

/// Данные экрана настроек (PRD 7.6) одной загрузкой.
class SettingsData {
    const SettingsData({
        required this.currentRate,
        required this.thresholdMinor,
        required this.notificationsEnabled,
        required this.accounts,
        required this.categories,
        required this.accrualStartDate,
        required this.themeMode,
    });

    final DailyRateRecord? currentRate;
    final int thresholdMinor;
    final bool notificationsEnabled;
    final List<Account> accounts;
    final List<Category> categories;

    /// Дата начала начислений (null — день первого запуска).
    final DateTime? accrualStartDate;

    /// Режим темы (тёмная/светлая).
    final AppThemeMode themeMode;
}

final settingsDataProvider = FutureProvider<SettingsData>((ref) async {
    final now = DateTime.now();
    final currentRate =
        await ref.watch(dailyRateRepositoryProvider).getEffectiveAt(now);
    final threshold =
        await ref.watch(settingsRepositoryProvider).getNegativeThresholdMinor();
    final notifications =
        await ref.watch(settingsRepositoryProvider).getNotificationsEnabled();
    final accounts = await ref.watch(accountsRepositoryProvider).getAllLive();
    final categories =
        await ref.watch(categoriesRepositoryProvider).getAllLive();
    final accrualStartDate =
        await ref.watch(settingsRepositoryProvider).getAccrualStartDate();
    final themeMode = await ref.watch(settingsRepositoryProvider).getThemeMode();

    return SettingsData(
        currentRate: currentRate,
        thresholdMinor: threshold,
        notificationsEnabled: notifications,
        accounts: accounts,
        categories: categories,
        accrualStartDate: accrualStartDate,
        themeMode: themeMode,
    );
});

/// Инвалидация всех провайдеров, зависящих от справочников и настроек.
/// Вызывается после мутаций на экране настроек.
void refreshAfterSettingsChange(WidgetRef ref) {
    ref.invalidate(settingsDataProvider);
    ref.invalidate(liveAccountsProvider);
    ref.invalidate(allCategoriesProvider);
    ref.invalidate(allCategoriesIncludingDeletedProvider);
    ref.invalidate(categoryNamesProvider);
    ref.invalidate(expenseCategoriesProvider);
    ref.invalidate(incomeCategoriesProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(operationsProvider);
}
