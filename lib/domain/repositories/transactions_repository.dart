import 'package:treasurer/domain/entities/operation.dart';

/// Доступ к журналу операций. Реализация поверх drift — этап 4 (SPEC 5).
abstract interface class TransactionsRepository {
    /// Все живые операции, от новых к старым.
    Future<List<TxOperation>> getAllLive();

    /// Операция по id, включая «мягко удалённую».
    Future<TxOperation?> getById(String id);

    /// Epoch ms локальной полуночи позднейшего живого начисления
    /// или null, если начислений ещё не было (SPEC 4.2).
    Future<int?> getLastAccrualDateMs();

    /// Есть ли живое начисление за указанный локальный день.
    Future<bool> hasAccrualForDay(DateTime localDay);

    /// Есть ли ЛЮБЫЕ операции по счёту (включая удалённые) — запрет
    /// удаления счёта с операциями (PRD 6.2).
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
