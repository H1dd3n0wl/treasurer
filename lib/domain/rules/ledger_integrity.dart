import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

/// Нарушение целостности журнала: сальдо счёта ушло в минус.
class LedgerViolation {
    const LedgerViolation({
        required this.accountName,
        required this.balanceMinor,
    });

    final String accountName;
    final int balanceMinor;
}

/// Целостность журнала после удаления/правки (PRD 5.2, решение владельца
/// от 29.12): сальдо буферного и обычных счетов не уходит в минус.
/// Основной счёт — исключение: уход в минус там часть модели дневной
/// нормы.
///
/// Инвариант — ИТОГОВОЕ сальдо счёта, тот же, что проверяет
/// `ensureSufficientFunds` при создании операций: поминутные «минусы в
/// прошлом» возможны задним числом и моделью разрешены, проверять их
/// здесь строже, чем при создании, нельзя.
///
/// Возвращает список нарушений (по одному на счёт); пустой список —
/// состояние журнала валидно.
List<LedgerViolation> ledgerBalanceViolations({
    required List<Account> accounts,
    required List<TxOperation> operations,
}) {
    final balances = BalanceCalculator.allAccountBalances(
        accounts: accounts,
        operations: operations,
    );
    final violations = <LedgerViolation>[];
    for (final account in accounts) {
        if (account.kind == AccountKind.main) continue;
        final balance = balances[account.id] ?? 0;
        if (balance < 0) {
            violations.add(
                LedgerViolation(accountName: account.name, balanceMinor: balance),
            );
        }
    }
    return violations;
}

/// Бросает DomainException, если после изменения журнала какое-то
/// не-основное сальдо отрицательно. Сообщение называет счёт и итог
/// и подсказывает удалить/уменьшить зависимые операции.
void ensureLedgerIntegrity({
    required List<LedgerViolation> violations,
    required String action,
}) {
    if (violations.isEmpty) return;
    final violation = violations.first;
    throw DomainException(
        'Нельзя $action операцию: счёт «${violation.accountName}» станет '
        '${formatMinor(violation.balanceMinor)}. Сначала удалите или '
        'уменьшите зависимые операции (переводы, расходы) с этого счёта.',
    );
}
