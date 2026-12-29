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

    /// Операция по id (в том числе «удалённая»).
    Future<TransactionRow?> getById(String id) {
        return (_db.select(_db.transactions)..where((tbl) => tbl.id.equals(id)))
            .getSingleOrNull();
    }

    /// Все операции, ВКЛЮЧАЯ мягко удалённые — для полного бэкапа (SPEC 8.2).
    Future<List<TransactionRow>> getAllIncludingDeleted() =>
        _db.select(_db.transactions).get();

    /// Дата позднейшего живого начисления (epoch ms) или null,
    /// если начислений ещё не было. Используется алгоритмом догоняния
    /// дневной нормы (SPEC 4.2).
    Future<int?> getLastAccrualDate() {
        return (_db.select(_db.transactions)
              ..where(
                  (tbl) =>
                      tbl.deletedAt.isNull() & tbl.type.equals('accrual'),
              )
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.accrualDate)])
              ..limit(1))
            .get()
            .then((rows) => rows.isEmpty ? null : rows.first.accrualDate);
    }

    /// Есть ли живое начисление за локальный день (epoch ms полуночи).
    Future<bool> hasLiveAccrualForDay(int dayMs) async {
        final rows = await (_db.select(_db.transactions)
              ..where(
                  (tbl) =>
                      tbl.deletedAt.isNull() &
                      tbl.type.equals('accrual') &
                      tbl.accrualDate.equals(dayMs),
              )
              ..limit(1))
            .get();
        return rows.isNotEmpty;
    }

    /// Есть ли ЛЮБЫЕ операции по счёту (включая мягко удалённые) —
    /// проверка перед удалением счёта: счёт с операциями удалить нельзя
    /// (замечание владельца от 28.12).
    Future<bool> hasAnyForAccount(String accountId) async {
        final rows = await (_db.select(_db.transactions)
              ..where(
                  (tbl) =>
                      tbl.accountId.equals(accountId) |
                      tbl.accountToId.equals(accountId),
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
