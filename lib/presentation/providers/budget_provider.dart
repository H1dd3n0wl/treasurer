import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

import 'repositories_providers.dart';
import 'usecases_providers.dart';

/// Данные экрана «Бюджет» — контроль локального баланса (PRD 7.4).
class BudgetData {
    const BudgetData({
        required this.snapshot,
        required this.thresholdMinor,
        required this.currentRate,
        required this.normHistory,
        required this.balanceByDayMinor,
    });

    final BalanceSnapshot snapshot;

    /// Допустимый минус (копейки); 0 — минус недопустим.
    final int thresholdMinor;
    final DailyRateRecord? currentRate;

    /// Вся история нормы, от старых к новым.
    final List<DailyRateRecord> normHistory;

    /// Локальный баланс на конец каждого из последних 30 дней.
    final List<int> balanceByDayMinor;

    /// Сколько остаётся до порога допустимого минуса.
    int get remainingToThresholdMinor =>
        snapshot.localBalanceMinor + thresholdMinor;

    /// Локальный баланс ниже допустимого минуса.
    bool get isBelowThreshold =>
        snapshot.localBalanceMinor < -thresholdMinor;
}

/// Загружает данные «Бюджета»; перед расчётом догоняет начисления (SPEC 4.2).
final budgetProvider = FutureProvider<BudgetData>((ref) async {
    await ref.read(runDailyAccrualsProvider)();

    final now = DateTime.now();
    final snapshot = await ref.read(balanceRepositoryProvider).snapshot();
    final threshold =
        await ref.read(settingsRepositoryProvider).getNegativeThresholdMinor();
    final normHistory = await ref.read(dailyRateRepositoryProvider).getHistory();
    final currentRate =
        await ref.read(dailyRateRepositoryProvider).getEffectiveAt(now);
    final accounts = await ref.read(accountsRepositoryProvider).getAllLive();
    final operations =
        await ref.read(transactionsRepositoryProvider).getAllLive();

    final kinds = {for (final account in accounts) account.id: account.kind};
    final balanceByDay = BalanceCalculator.localBalanceByDay(
        accountKinds: kinds,
        operations: operations,
        today: now,
        days: 30,
    );

    return BudgetData(
        snapshot: snapshot,
        thresholdMinor: threshold,
        currentRate: currentRate,
        normHistory: normHistory,
        balanceByDayMinor: balanceByDay,
    );
});
