import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/usecases/get_dashboard_data.dart';

import 'repositories_providers.dart';
import 'usecases_providers.dart';

/// Провайдер данных дашборда: тонкая обёртка над usecase'ом
/// GetDashboardData (SPEC 5); вся логика — в домене.
final getDashboardDataProvider = Provider<GetDashboardData>(
    (ref) => GetDashboardData(
        balanceRepository: ref.watch(balanceRepositoryProvider),
        dailyRateRepository: ref.watch(dailyRateRepositoryProvider),
        settingsRepository: ref.watch(settingsRepositoryProvider),
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
    ),
);

/// Дашборд (PRD 7.1). Перед расчётом догоняет начисления дневной нормы —
/// точка вызова RunDailyAccruals по SPEC 4.2 («при запуске приложения,
/// до расчёта дашборда»). Начисления идемпотентны, повторный вызов безопасен.
class DashboardNotifier extends AsyncNotifier<DashboardData> {
    @override
    Future<DashboardData> build() => _load();

    Future<DashboardData> _load() async {
        await ref.read(runDailyAccrualsProvider)();
        // Проверка порога сразу после начислений (SPEC 4.3).
        await ref.read(checkThresholdAlertProvider)();
        return ref.read(getDashboardDataProvider)();
    }

    /// Обновление после мутаций (без мигания индикатора загрузки).
    Future<void> refresh() async {
        state = await AsyncValue.guard(_load);
    }
}

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardData>(
        DashboardNotifier.new,
    );
