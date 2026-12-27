import 'package:uuid/uuid.dart';

import '../../core/utils/dates.dart';
import '../entities/operation.dart';
import '../repositories/accounts_repository.dart';
import '../repositories/daily_rate_repository.dart';
import '../repositories/transactions_repository.dart';

/// Итог выполнения начислений — для отображения в UI («+2100 за 3 дня»).
class AccrualSummary {
    const AccrualSummary({
        required this.createdCount,
        required this.totalAmountMinor,
    });

    /// Сколько начислений создано при этом запуске.
    final int createdCount;

    /// Сумма всех созданных начислений (копейки).
    final int totalAmountMinor;
}

/// Догоняющее начисление дневной нормы (PRD 5.1, SPEC 4.2).
///
/// Правила:
/// - норма начисляется за КАЖДЫЙ календарный день начиная с дня создания
///   основного счёта (первого запуска), включая пропущенные;
/// - день без действующей нормы (не задана или ≤ 0) начисления не получает;
///   прошедшие дни задним числом не доначисляются;
/// - идемпотентно: за день создаётся не более одного живого начисления
///   (страховка от повторов — уникальный индекс в БД);
/// - норма для дня = запись истории с максимальным effectiveFrom ≤ полуночи дня;
/// - точка вызова: при запуске приложения и перед операциями записи в журнал.
class RunDailyAccruals {
    RunDailyAccruals({
        required AccountsRepository accountsRepository,
        required TransactionsRepository transactionsRepository,
        required DailyRateRepository dailyRateRepository,
    })  : _accounts = accountsRepository,
          _transactions = transactionsRepository,
          _rates = dailyRateRepository;

    final AccountsRepository _accounts;
    final TransactionsRepository _transactions;
    final DailyRateRepository _rates;

    static const _uuid = Uuid();

    Future<AccrualSummary> call({DateTime? now}) async {
        final moment = now ?? DateTime.now();
        final main = await _accounts.getMain();

        // День старта: следующий после позднейшего живого начисления,
        // либо день создания основного счёта (первый запуск).
        final lastAccrualMs = await _transactions.getLastAccrualDateMs();
        final startDay = lastAccrualMs == null
            ? localMidnight(
                DateTime.fromMillisecondsSinceEpoch(main.createdAtMs),
            )
            : nextDay(DateTime.fromMillisecondsSinceEpoch(lastAccrualMs));
        final today = localMidnight(moment);

        var created = 0;
        var total = 0;
        var day = startDay;
        while (!day.isAfter(today)) {
            final rate = await _rates.getEffectiveAt(day);
            final rateMinor = rate?.rateMinor ?? 0;
            final alreadyExists = await _transactions.hasAccrualForDay(day);

            if (rateMinor > 0 && !alreadyExists) {
                final dayMs = day.millisecondsSinceEpoch;
                await _transactions.add(TxOperation(
                    id: _uuid.v4(),
                    type: OperationType.accrual,
                    amountMinor: rateMinor,
                    accountId: main.id,
                    dateMs: dayMs,
                    accrualDateMs: dayMs,
                ));
                created++;
                total += rateMinor;
            }
            day = nextDay(day);
        }
        return AccrualSummary(createdCount: created, totalAmountMinor: total);
    }
}
