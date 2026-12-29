import 'package:drift/drift.dart';

import 'package:treasurer/data/database/app_database.dart';

/// DAO для таблицы счетов.
///
/// Удаление только «мягкое»: проставляется deletedAt, физических DELETE
/// нет (задел под облачную синхронизацию, SPEC 10).
class AccountsDao {
    AccountsDao(this._db);

    final AppDatabase _db;

    /// Все живые счета (не удалённые и не в архиве), по sortOrder.
    Future<List<AccountRow>> getAllLive() {
        return (_db.select(_db.accounts)
              ..where(
                  (tbl) =>
                      tbl.deletedAt.isNull() & tbl.isArchived.equals(false),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sortOrder)]))
            .get();
    }

    /// Все счета, ВКЛЮЧАЯ мягко удалённые — для полного бэкапа (SPEC 8.2).
    Future<List<AccountRow>> getAllIncludingDeleted() =>
        _db.select(_db.accounts).get();

    /// Счёт по id (в том числе «удалённый»).
    Future<AccountRow?> getById(String id) {
        return (_db.select(_db.accounts)..where((tbl) => tbl.id.equals(id)))
            .getSingleOrNull();
    }

    /// Количество живых счетов.
    Future<int> countLive() async {
        final rows = await getAllLive();
        return rows.length;
    }

    /// Добавление счёта.
    Future<void> insert(AccountsCompanion entry) =>
        _db.into(_db.accounts).insert(entry);

    /// Обновление полей счёта (id внутри companion определяет запись).
    Future<void> update(AccountsCompanion entry) {
        return (_db.update(_db.accounts)
              ..where((tbl) => tbl.id.equals(entry.id.value)))
            .write(entry);
    }

    /// Мягкое удаление: проставить deletedAt и updatedAt.
    Future<void> softDelete(String id, {required int timestampMs}) {
        return (_db.update(_db.accounts)..where((tbl) => tbl.id.equals(id))).write(
            AccountsCompanion(
                deletedAt: Value(timestampMs),
                updatedAt: Value(timestampMs),
            ),
        );
    }
}
