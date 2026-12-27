import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/balance_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:treasurer/domain/services/balance_calculator.dart';

/// Реализация BalanceRepository: берёт живые счета и операции из
/// доменных репозиториев и считает через BalanceCalculator (SPEC 4.1).
///
/// Для MVP-объёмов (тысячи записей) полной выгрузки достаточно;
/// SQL-агрегаты — возможная оптимизация v2.
class DriftBalanceRepository implements BalanceRepository {
    DriftBalanceRepository(this._accounts, this._transactions);

    final AccountsRepository _accounts;
    final TransactionsRepository _transactions;

    @override
    Future<BalanceSnapshot> snapshot() async {
        final accounts = await _accounts.getAllLive();
        final operations = await _transactions.getAllLive();
        return BalanceCalculator.composeSnapshot(
            accounts: accounts,
            operations: operations,
        );
    }
}
