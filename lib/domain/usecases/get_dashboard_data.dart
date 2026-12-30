import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/balance_repository.dart';
import 'package:treasurer/domain/repositories/daily_rate_repository.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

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

/// Загружает данные дашборда (PRD 7.1) одним срезом: балансы, текущая
/// норма, порог, расходы за сегодня/месяц и последние операции.
/// Догоняющие начисления и проверка порога — задача вызывающей
/// стороны (SPEC 4.2, 4.3); usecase только читает данные.
class GetDashboardData {
    GetDashboardData({
        required BalanceRepository balanceRepository,
        required DailyRateRepository dailyRateRepository,
        required SettingsRepository settingsRepository,
        required TransactionsRepository transactionsRepository,
    })  : _balance = balanceRepository,
          _rates = dailyRateRepository,
          _settings = settingsRepository,
          _transactions = transactionsRepository;

    final BalanceRepository _balance;
    final DailyRateRepository _rates;
    final SettingsRepository _settings;
    final TransactionsRepository _transactions;

    Future<DashboardData> call() async {
        final now = DateTime.now();
        final snapshot = await _balance.snapshot();
        final currentRate = await _rates.getEffectiveAt(now);
        final threshold = await _settings.getNegativeThresholdMinor();

        // Границы «сегодня» и «текущий месяц» — локальная полночь.
        final todayStart = localMidnight(now).millisecondsSinceEpoch;
        final tomorrowStart = nextDay(localMidnight(now)).millisecondsSinceEpoch;
        final monthStart =
            DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
        final nextMonthStart =
            DateTime(now.year, now.month + 1, 1).millisecondsSinceEpoch;

        // SQL-агрегаты вместо полной выгрузки журнала (SPEC 13):
        // дашборду не нужны все операции — только последние 5 и суммы.
        final lastOperations = await _transactions.getRecentLive(limit: 5);
        final todayExpense = await _transactions.sumExpenses(
            fromMsInclusive: todayStart,
            toMsExclusive: tomorrowStart,
        );
        final monthExpense = await _transactions.sumExpenses(
            fromMsInclusive: monthStart,
            toMsExclusive: nextMonthStart,
        );

        return DashboardData(
            snapshot: snapshot,
            currentRate: currentRate,
            thresholdMinor: threshold,
            todayExpenseMinor: todayExpense,
            monthExpenseMinor: monthExpense,
            lastOperations: lastOperations,
        );
    }
}
