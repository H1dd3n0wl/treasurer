import 'package:drift/drift.dart';

import 'package:treasurer/data/database/app_database.dart';

/// DAO для таблицы категорий.
///
/// Категории не удаляются физически: встроенные скрываются через isHidden
/// (PRD 6.3), пользовательские — через мягкое удаление (deletedAt).
class CategoriesDao {
    CategoriesDao(this._db);

    final AppDatabase _db;

    /// Все живые категории, отсортированные по sortOrder.
    Future<List<CategoryRow>> getAllLive() {
        return (_db.select(_db.categories)
              ..where((tbl) => tbl.deletedAt.isNull())
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sortOrder)]))
            .get();
    }

    /// Все категории, ВКЛЮЧАЯ мягко удалённые — для отображения имён
    /// в старых операциях после удаления категории.
    Future<List<CategoryRow>> getAllIncludingDeleted() {
        return (_db.select(_db.categories)
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sortOrder)]))
            .get();
    }

    /// Живые видимые категории одного типа ('expense' | 'income');
    /// скрытые встроенные в пикерах не показываются.
    Future<List<CategoryRow>> getByKind(String kind) {
        return (_db.select(_db.categories)
              ..where(
                  (tbl) =>
                      tbl.deletedAt.isNull() &
                      tbl.isHidden.equals(false) &
                      tbl.kind.equals(kind),
                  )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.sortOrder)]))
            .get();
    }

    /// Категория по id (в том числе «удалённая»).
    Future<CategoryRow?> getById(String id) {
        return (_db.select(_db.categories)..where((tbl) => tbl.id.equals(id)))
            .getSingleOrNull();
    }

    /// Добавление категории.
    Future<void> insert(CategoriesCompanion entry) =>
        _db.into(_db.categories).insert(entry);

    /// Обновление полей категории.
    Future<void> update(CategoriesCompanion entry) {
        return (_db.update(_db.categories)
              ..where((tbl) => tbl.id.equals(entry.id.value)))
            .write(entry);
    }

    /// Мягкое удаление: проставить deletedAt и updatedAt.
    Future<void> softDelete(String id, {required int timestampMs}) {
        return (_db.update(_db.categories)..where((tbl) => tbl.id.equals(id))).write(
            CategoriesCompanion(
                deletedAt: Value(timestampMs),
                updatedAt: Value(timestampMs),
            ),
        );
    }

    /// Физическое удаление строки — только для категорий без операций.
    Future<void> hardDelete(String id) {
        return (_db.delete(_db.categories)..where((tbl) => tbl.id.equals(id))).go();
    }
}
