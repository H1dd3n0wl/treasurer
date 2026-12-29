import '../../../core/utils/money.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

/// Доменное исключение «недостаточно денег».
class InsufficientFundsException extends DomainException {
    const InsufficientFundsException(super.message);
}

/// Правило остатка (замечание владельца от 28.12): сальдо буферного и
/// обычных счетов не может уходить в минус. Основной счёт — исключение:
/// уход в минус там является частью модели дневной нормы (PRD 5.2).
///
/// [replacing] — операция, которая заменяется при редактировании: её эффект
/// исключается из текущего баланса перед проверкой.
Future<void> ensureSufficientFunds({
    required AccountsRepository accountsRepository,
    required TransactionsRepository transactionsRepository,
    required Account account,
    required int amountMinor,
    TxOperation? replacing,
}) async {
    if (account.kind == AccountKind.main) return;

    final allOperations = await transactionsRepository.getAllLive();
    final operations = replacing == null
        ? allOperations
        : allOperations.where((op) => op.id != replacing.id).toList();
    final accounts = await accountsRepository.getAllLive();
    final balances = BalanceCalculator.allAccountBalances(
        accounts: accounts,
        operations: operations,
    );
    final balance = balances[account.id] ?? 0;
    if (balance < amountMinor) {
        throw InsufficientFundsException(
            'Недостаточно денег на счёте «${account.name}»: '
            'доступно ${formatMinor(balance)}, нужно ${formatMinor(amountMinor)}',
        );
    }
}
