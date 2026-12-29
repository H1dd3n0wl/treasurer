import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';

import 'package:treasurer/presentation/providers/repositories_providers.dart';
import 'package:treasurer/presentation/providers/usecases_providers.dart';

/// Данные дашборда одной загрузкой (PRD 7.1).
class DashboardData {
    const DashboardData({
        required this.snapshot,
        required this.currentRate,
        required this.thresholdMinor,
        required this.todayExpenseMinor,
        required this.monthExpenseMinor,
        required this.lastOperations,
    });

    final BalanceSnapshot snapshot;
    final DailyRateRecord? currentRate;

    /// Допустимый минус (копейки); 0 — минус недопустим. Перенесено
    /// из удалённого экрана «Бюджет» (PRD 7.1).
    final int thresholdMinor;

    /// Расходы за сегодня и за текущий месяц (копейки).
    final int todayExpenseMinor;
    final int monthExpenseMinor;

    /// Последние операции (до 5), от новых к старым.
    final List<TxOperation> lastOperations;

    bool get rateMissing => currentRate == null;

    /// Сколько остаётся до порога допустимого минуса.
    int get remainingToThresholdMinor =>
        snapshot.localBalanceMinor + thresholdMinor;

    /// Локальный баланс ниже допустимого минуса.
    bool get isBelowThreshold =>
        snapshot.localBalanceMinor < -thresholdMinor;
}

/// Загружает дашборд. Перед расчётом догоняет начисления дневной нормы —
/// точка вызова RunDailyAccruals по SPEC 4.2 («при запуске приложения,
/// до расчёта дашборда»). Начисления идемпотентны, повторный вызов безопасен.
class DashboardNotifier extends AsyncNotifier<DashboardData> {
    @override
    Future<DashboardData> build() => _load();

    Future<DashboardData> _load() async {
        await ref.read(runDailyAccrualsProvider)();
        // Проверка порога сразу после начислений (SPEC 4.3).
        await ref.read(checkThresholdAlertProvider)();

        final now = DateTime.now();
        final snapshot = await ref.read(balanceRepositoryProvider).snapshot();
        final currentRate =
            await ref.read(dailyRateRepositoryProvider).getEffectiveAt(now);
        final threshold =
            await ref.read(settingsRepositoryProvider).getNegativeThresholdMinor();
        final operations =
            await ref.read(transactionsRepositoryProvider).getAllLive();

        var todayExpense = 0;
        var monthExpense = 0;
        for (final operation in operations) {
            if (operation.type != OperationType.expense) continue;
            final date =
                DateTime.fromMillisecondsSinceEpoch(operation.dateMs);
            if (isSameLocalDay(date, now)) {
                todayExpense += operation.amountMinor;
            }
            if (date.year == now.year && date.month == now.month) {
                monthExpense += operation.amountMinor;
            }
        }

        return DashboardData(
            snapshot: snapshot,
            currentRate: currentRate,
            thresholdMinor: threshold,
            todayExpenseMinor: todayExpense,
            monthExpenseMinor: monthExpense,
            lastOperations: operations.take(5).toList(),
        );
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
