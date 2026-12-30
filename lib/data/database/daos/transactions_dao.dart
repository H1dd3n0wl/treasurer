import 'package:drift/drift.dart';

import 'package:treasurer/data/database/app_database.dart';

/// DAO для таблицы операций (журнал ledger, SPEC 3.2).
class TransactionsDao {
    TransactionsDao(this._db);

    final AppDatabase _db;

    /// Все живые операции, от новых к старым.
    Future<List<TransactionRow>> getAllLive() {
        return (_db.select(_db.transactions)
              ..where((tbl) => tbl.deletedAt.isNull())
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.date)]))
            .get();
    }

    /// Последние [limit] живых операций, от новых к старым — SQL LIMIT
    /// вместо полной выгрузки (SPEC 13, дашборд: «последние 5 SQL-ом»).
    Future<List<TransactionRow>> getRecentLive({required int limit}) {
        return (_db.select(_db.transactions)
              ..where((tbl) => tbl.deletedAt.isNull())
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.date)])
              ..limit(limit))
            .get();
    }

    /// Сумма расходов за полуинтервал [fromMsInclusive, toMsExclusive) —
    /// SQL SUM вместо полной выгрузки (SPEC 13; расходы за сегодня
    /// и за текущий месяц на дашборде).
    Future<int> sumExpensesBetween({
        required int fromMsInclusive,
        required int toMsExclusive,
    }) async {
        final query = _db.selectOnly(_db.transactions)
          ..addColumns([_db.transactions.amount.sum()])
          ..where(
              _db.transactions.deletedAt.isNull() &
                  _db.transactions.type.equals('expense') &
                  _db.transactions.date.isBiggerOrEqualValue(fromMsInclusive) &
                  _db.transactions.date.isSmallerThanValue(toMsExclusive),
          );
        final row = await query.getSingle();
        return row.read(_db.transactions.amount.sum()) ?? 0;
    }

    /// Операция по id (в том числе «удалённая»).
    Future<TransactionRow?> getById(String id) {
        return (_db.select(_db.transactions)..where((tbl) => tbl.id.equals(id)))
            .getSingleOrNull();
    }

    /// Все операции, ВКЛЮЧАЯ мягко удалённые — для полного бэкапа (SPEC 8.2).
    Future<List<TransactionRow>> getAllIncludingDeleted() =>
        _db.select(_db.transactions).get();

    /// Есть ли ЖИВЫЕ операции по счёту — проверка перед удалением счёта:
    /// счёт с живыми операциями удалить нельзя (PRD 6.2). Решение
    /// владельца от 30.12: мягко удалённые операции НЕ мешают — удаление
    /// счёта само мягкое (строка счёта остаётся), внешние ключи
    /// удалённых операций не нарушаются.
    Future<bool> hasAnyForAccount(String accountId) async {
        final rows = await (_db.select(_db.transactions)
              ..where(
                  (tbl) =>
                      tbl.deletedAt.isNull() &
                      (tbl.accountId.equals(accountId) |
                          tbl.accountToId.equals(accountId)),
              )
              ..limit(1))
            .get();
        return rows.isNotEmpty;
    }

    /// Есть ли ЛЮБЫЕ операции по категории (включая мягко удалённые) —
    /// определяет способ удаления категории (PRD 6.3): даже удалённые
    /// операции сохраняют ссылку на категорию (мягкое удаление вместо
    /// физического, иначе нарушение внешнего ключа).
    Future<bool> hasAnyForCategory(String categoryId) async {
        final rows = await (_db.select(_db.transactions)
              ..where((tbl) => tbl.categoryId.equals(categoryId))
              ..limit(1))
            .get();
        return rows.isNotEmpty;
    }

    /// Физически удаляет все живые начисления (system rows) — используется
    /// при полной регенерации (SPEC 4.2).
    Future<void> deleteAllAccruals() async {
        await (_db.delete(_db.transactions)
              ..where(
                  (tbl) =>
                      tbl.deletedAt.isNull() & tbl.type.equals('accrual'),
              ))
            .go();
    }

    /// Добавление операции.
    Future<void> insert(TransactionsCompanion entry) =>
        _db.into(_db.transactions).insert(entry);

    /// Обновление полей операции.
    Future<void> update(TransactionsCompanion entry) {
        return (_db.update(_db.transactions)
              ..where((tbl) => tbl.id.equals(entry.id.value)))
            .write(entry);
    }

    /// Мягкое удаление: проставить deletedAt и updatedAt.
    Future<void> softDelete(String id, {required int timestampMs}) {
        return (_db.update(_db.transactions)..where((tbl) => tbl.id.equals(id))).write(
            TransactionsCompanion(
                deletedAt: Value(timestampMs),
                updatedAt: Value(timestampMs),
            ),
        );
    }
}
