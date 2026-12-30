import 'package:treasurer/domain/entities/operation.dart';

/// Доступ к журналу операций. Реализация поверх drift — этап 4 (SPEC 5).
abstract interface class TransactionsRepository {
    /// Все живые операции, от новых к старым.
    Future<List<TxOperation>> getAllLive();

    /// Последние [limit] живых операций — SQL LIMIT, без полной выгрузки
    /// (SPEC 13: дашборд — «последние 5 SQL-ом»).
    Future<List<TxOperation>> getRecentLive({required int limit});

    /// Сумма расходов за полуинтервал [fromMsInclusive, toMsExclusive) —
    /// SQL SUM (SPEC 13: расходы за сегодня/месяц на дашборде).
    Future<int> sumExpenses({
        required int fromMsInclusive,
        required int toMsExclusive,
    });

    /// Операция по id, включая «мягко удалённую».
    Future<TxOperation?> getById(String id);

    /// Есть ли ЖИВЫЕ операции по счёту — запрет удаления счёта
    /// с живыми операциями (PRD 6.2; решение владельца от 30.12:
    /// мягко удалённые операции не мешают — удаление счёта само
    /// мягкое, внешние ключи не нарушаются).
    Future<bool> hasAnyForAccount(String accountId);

    /// Есть ли ЛЮБЫЕ операции по категории (включая удалённые) —
    /// определяет способ удаления категории: полное или мягкое (PRD 6.3).
    Future<bool> hasAnyForCategory(String categoryId);

    /// Физически удаляет ВСЕ начисления (type = accrual). Используется
    /// при полной регенерации начислений (группировка по периодам,
    /// решение владельца от 28.12, SPEC 4.2).
    Future<void> deleteAllAccruals();

    /// Добавление операции; createdAt/updatedAt проставляет реализация.
    Future<void> add(TxOperation operation);

    Future<void> update(TxOperation operation);

    /// Мягкое удаление: начисление за день можно «освободить» и создать заново.
    Future<void> softDelete(String id, {required DateTime at});
}
