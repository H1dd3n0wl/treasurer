import 'package:uuid/uuid.dart';

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/daily_rate_repository.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

/// Итог выполнения начислений — для отображения в UI («+2100 за 3 дня»).
class AccrualSummary {
    const AccrualSummary({
        required this.createdCount,
        required this.totalAmountMinor,
    });

    /// Сколько групп начислений создано.
    final int createdCount;

    /// Сумма всех начислений (копейки).
    final int totalAmountMinor;
}

/// Догоняющее начисление дневной нормы (PRD 5.1, SPEC 4.2).
///
/// Алгоритм (обновлён по решению владельца от 29.12):
/// - окно начислений — от **даты начала начислений** (настройка; по
///   умолчанию — день первого запуска) до сегодня, включительно;
/// - норма каждого дня берётся из истории (запись с максимальным
///   `effectiveFrom` ≤ полуночи дня); день без нормы пропускается;
/// - **дни группируются по календарным месяцам**: одна запись = один
///   месяц (или его часть от даты начала / до сегодня), сумма = нормы
///   всех дней периода. В записи явно виден диапазон: `accrualDate` —
///   первый день периода, `date` — последний (решение владельца
///   от 29.12: «начисление (28.12)» неинформативно);
/// - перед генерацией все начисления физически удаляются и создаются
///   заново — алгоритм детерминированный и самовосстанавливающийся
///   (смена даты начала или нормы автоматически пересчитывает историю);
/// - точка вызова: при запуске приложения (загрузка дашборда), после
///   операций записи в журнал и **сразу после смены даты начала либо
///   дневной нормы** в настройках.
class RunDailyAccruals {
    RunDailyAccruals({
        required AccountsRepository accountsRepository,
        required TransactionsRepository transactionsRepository,
        required DailyRateRepository dailyRateRepository,
        required SettingsRepository settingsRepository,
    })  : _accounts = accountsRepository,
          _transactions = transactionsRepository,
          _rates = dailyRateRepository,
          _settings = settingsRepository;

    final AccountsRepository _accounts;
    final TransactionsRepository _transactions;
    final DailyRateRepository _rates;
    final SettingsRepository _settings;

    static const _uuid = Uuid();

    Future<AccrualSummary> call({DateTime? now}) async {
        final moment = now ?? DateTime.now();
        final main = await _accounts.getMain();

        final accrualStart = await _settings.getAccrualStartDate();
        final startDay = accrualStart != null
            ? localMidnight(accrualStart)
            : localMidnight(
                DateTime.fromMillisecondsSinceEpoch(main.createdAtMs),
            );
        final today = localMidnight(moment);

        // История нормы один раз; ретроактивное правило (решение владельца
        // от 28.12): дни от даты начала ДО появления первой нормы
        // начисляются по первой известной норме.
        final history = await _rates.getHistory();

        int? rateForDay(DateTime day) {
            final dayMs = localMidnightMs(day);
            DailyRateRecord? best;
            for (final record in history) {
                if (record.effectiveFromMs <= dayMs &&
                    (best == null ||
                        record.effectiveFromMs > best.effectiveFromMs)) {
                    best = record;
                }
            }
            if (best != null) return best.rateMinor;
            if (history.isNotEmpty) return history.first.rateMinor;
            return null;
        }

        // Полная регенерация: сначала удаляем старые начисления.
        await _transactions.deleteAllAccruals();

        var created = 0;
        var total = 0;

        // Идём по календарным месяцам окна [startDay .. today].
        var monthStart = DateTime(startDay.year, startDay.month);
        while (!monthStart.isAfter(today)) {
            final lastOfMonth = DateTime(
                monthStart.year,
                monthStart.month + 1,
                0,
            ); // последний день месяца
            final first = monthStart.isBefore(startDay)
                ? startDay
                : monthStart;
            final last = lastOfMonth.isAfter(today) ? today : lastOfMonth;

            // Сумма норм по дням периода; дни без нормы не учитываются.
            var amount = 0;
            var days = 0;
            var day = first;
            while (!day.isAfter(last)) {
                final rate = rateForDay(day) ?? 0;
                if (rate > 0) {
                    amount += rate;
                    days++;
                }
                day = nextDay(day);
            }

            if (amount > 0) {
                await _transactions.add(TxOperation(
                    id: _uuid.v4(),
                    type: OperationType.accrual,
                    amountMinor: amount,
                    accountId: main.id,
                    dateMs: last.millisecondsSinceEpoch,
                    accrualDateMs: first.millisecondsSinceEpoch,
                    note: 'Норма за $days дн.',
                ));
                created++;
                total += amount;
            }

            monthStart = DateTime(monthStart.year, monthStart.month + 1);
        }

        return AccrualSummary(createdCount: created, totalAmountMinor: total);
    }
}
