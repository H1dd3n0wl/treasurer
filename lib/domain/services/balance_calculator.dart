import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/entities/operation.dart';

/// Чистые формулы балансов (PRD 5.6, SPEC 4.1). Без Flutter и БД —
/// только входные данные, поэтому легко тестируется.
///
/// Локальный баланс =
///     + все начисления (accrual)
///     + доходы, зачисленные на основной счёт
///     + переводы буфер → основной
///     − все расходы (с любого счёта)
///     (переводы из основного запрещены — PRD 5.4)
class BalanceCalculator {
    BalanceCalculator._();

    /// Локальный баланс по журналу операций.
    static int localBalance({
        required Map<String, AccountKind> accountKinds,
        required List<TxOperation> operations,
    }) {
        var total = 0;
        for (final op in operations) {
            switch (op.type) {
                case OperationType.accrual:
                    total += op.amountMinor;
                case OperationType.expense:
                    // Любой расход уменьшает локальный баланс (PRD 5.2).
                    total -= op.amountMinor;
                case OperationType.income:
                    if (accountKinds[op.accountId] == AccountKind.main) {
                        total += op.amountMinor;
                    }
                case OperationType.transfer:
                    final from = accountKinds[op.accountId];
                    final to = op.accountToId == null
                            ? null
                            : accountKinds[op.accountToId!];
                    if (from == AccountKind.buffer && to == AccountKind.main) {
                        total += op.amountMinor;
                    }
            }
        }
        return total;
    }

    /// Баланс каждого счёта одним проходом по операциям:
    /// initialBalance (только regular) + поступления − списания.
    static Map<String, int> allAccountBalances({
        required List<Account> accounts,
        required List<TxOperation> operations,
    }) {
        final balances = {
            for (final account in accounts) account.id: account.initialBalanceMinor,
        };
        for (final op in operations) {
            switch (op.type) {
                case OperationType.expense:
                    balances[op.accountId] =
                            (balances[op.accountId] ?? 0) - op.amountMinor;
                case OperationType.income:
                case OperationType.accrual:
                    balances[op.accountId] =
                            (balances[op.accountId] ?? 0) + op.amountMinor;
                case OperationType.transfer:
                    balances[op.accountId] =
                            (balances[op.accountId] ?? 0) - op.amountMinor;
                    balances[op.accountToId!] =
                            (balances[op.accountToId!] ?? 0) +
                            (op.amountToMinor ?? op.amountMinor);
            }
        }
        return balances;
    }

    /// Полный срез балансов приложения (для BalanceRepository, этап 4).
    static BalanceSnapshot composeSnapshot({
        required List<Account> accounts,
        required List<TxOperation> operations,
    }) {
        Account? main;
        Account? buffer;
        for (final account in accounts) {
            if (account.kind == AccountKind.main) main = account;
            if (account.kind == AccountKind.buffer) buffer = account;
        }
        if (main == null || buffer == null) {
            throw const DomainException('Основной или буферный счёт не найден');
        }
        final kinds = {for (final account in accounts) account.id: account.kind};
        return BalanceSnapshot(
            localBalanceMinor: localBalance(
                accountKinds: kinds,
                operations: operations,
            ),
            mainAccountId: main.id,
            bufferAccountId: buffer.id,
            accountBalancesMinor: allAccountBalances(
                accounts: accounts,
                operations: operations,
            ),
        );
    }

    /// Локальный баланс на КОНЕЦ каждого из последних [days] дней
    /// (включая [today]) — точки для графика на экране «Бюджет» (PRD 7.4).
    /// Возвращает ровно [days] значений, от старого дня к новому.
    static List<int> localBalanceByDay({
        required Map<String, AccountKind> accountKinds,
        required List<TxOperation> operations,
        required DateTime today,
        required int days,
    }) {
        final todayMidnight = localMidnight(today);
        final dayStarts = List.generate(
            days,
            (index) => DateTime(
                todayMidnight.year,
                todayMidnight.month,
                todayMidnight.day - (days - 1 - index),
            ),
        );

        // Многодневные начисления разворачиваются в дневные приращения
        // (решение владельца от 29.12): запись «01.12 – 29.12 · 15/день»
        // растёт на графике линейно каждый день, а не одним скачком
        // в последний день периода.
        final sorted = _spreadAccrualsByDay(operations)
            ..sort((a, b) => a.dateMs.compareTo(b.dateMs));

        final result = <int>[];
        var total = 0;
        var cursor = 0;
        for (final dayStart in dayStarts) {
            final dayEndMs = nextDay(dayStart).millisecondsSinceEpoch;
            // Применяем все операции, случившиеся до конца этого дня
            // (включая всё, что было до начала окна — они задают «базу»).
            while (cursor < sorted.length && sorted[cursor].dateMs < dayEndMs) {
                total += _localDelta(sorted[cursor], accountKinds);
                cursor++;
            }
            result.add(total);
        }
        return result;
    }

    /// Вклад одной операции в локальный баланс.
    static int _localDelta(
        TxOperation op,
        Map<String, AccountKind> accountKinds,
    ) {
        switch (op.type) {
            case OperationType.accrual:
                return op.amountMinor;
            case OperationType.expense:
                return -op.amountMinor;
            case OperationType.income:
                return accountKinds[op.accountId] == AccountKind.main
                        ? op.amountMinor
                        : 0;
            case OperationType.transfer:
                final from = accountKinds[op.accountId];
                final to = op.accountToId == null
                        ? null
                        : accountKinds[op.accountToId!];
                if (from == AccountKind.buffer && to == AccountKind.main) {
                    return op.amountMinor;
                }
                return 0;
        }
    }

    /// Разворачивает многодневные начисления в синтетические операции
    /// по одному дню периода: сумма делится поровну, остаток
    /// распределяется по первым дням (чтобы итог совпадал копейка
    /// в копейку). Начисления без `accrualDate` (однодневные) остаются
    /// как есть.
    static List<TxOperation> _spreadAccrualsByDay(List<TxOperation> operations) {
        final result = <TxOperation>[];
        for (final op in operations) {
            if (op.type != OperationType.accrual || op.accrualDateMs == null) {
                result.add(op);
                continue;
            }
            final first = localMidnight(
                DateTime.fromMillisecondsSinceEpoch(op.accrualDateMs!),
            );
            final last = localMidnight(
                DateTime.fromMillisecondsSinceEpoch(op.dateMs),
            );
            final days = last.difference(first).inDays + 1;
            if (days <= 1) {
                result.add(op);
                continue;
            }
            final perDay = op.amountMinor ~/ days;
            var remainder = op.amountMinor - perDay * days;
            var day = first;
            while (!day.isAfter(last)) {
                var delta = perDay;
                if (remainder > 0) {
                    delta++;
                    remainder--;
                }
                result.add(
                    TxOperation(
                        id: '${op.id}@${day.millisecondsSinceEpoch}',
                        type: OperationType.accrual,
                        amountMinor: delta,
                        accountId: op.accountId,
                        dateMs: day.millisecondsSinceEpoch,
                        accrualDateMs: day.millisecondsSinceEpoch,
                    ),
                );
                day = nextDay(day);
            }
        }
        return result;
    }
}
