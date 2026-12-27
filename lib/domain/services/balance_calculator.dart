import '../../core/errors/domain_exception.dart';
import '../entities/account.dart';
import '../entities/balance_snapshot.dart';
import '../entities/operation.dart';

/// Чистые формулы балансов (PRD 5.6, SPEC 4.1). Без Flutter и БД —
/// только входные данные, поэтому легко тестируется.
///
/// Локальный баланс =
///     + все начисления (accrual)
///     + доходы, зачисленные на основной счёт
///     + переводы буфер → основной
///     − все расходы (с любого счёта)
///     − переводы основной → буфер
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
                    final to =
                        op.accountToId == null ? null : accountKinds[op.accountToId!];
                    if (from == AccountKind.buffer && to == AccountKind.main) {
                        total += op.amountMinor;
                    } else if (from == AccountKind.main && to == AccountKind.buffer) {
                        total -= op.amountMinor;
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
                    balances[op.accountToId!] = (balances[op.accountToId!] ?? 0) +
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
            localBalanceMinor:
                localBalance(accountKinds: kinds, operations: operations),
            mainAccountId: main.id,
            bufferAccountId: buffer.id,
            accountBalancesMinor:
                allAccountBalances(accounts: accounts, operations: operations),
        );
    }
}
