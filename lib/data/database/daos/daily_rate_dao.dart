import 'package:drift/drift.dart';

import 'package:treasurer/data/database/app_database.dart';

/// DAO для истории дневной нормы (SPEC 3.2).
///
/// Записи не удаляются никогда: история изменений нормы хранится целиком.
class DailyRateDao {
    DailyRateDao(this._db);

    final AppDatabase _db;

    /// Вся история нормы, от старых записей к новым.
    Future<List<DailyRateRow>> getAll() {
        return (_db.select(_db.dailyRateHistory)
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.effectiveFrom)]))
            .get();
    }

    /// Норма, действующая на момент nowMs: запись с максимальным
    /// effectiveFrom, не превышающим nowMs. null — нормы ещё не задано.
    Future<DailyRateRow?> getEffectiveAt(int nowMs) {
        return (_db.select(_db.dailyRateHistory)
              ..where((tbl) => tbl.effectiveFrom.isSmallerOrEqualValue(nowMs))
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.effectiveFrom)])
              ..limit(1))
            .getSingleOrNull();
    }

    /// Добавление записи нормы (новая норма действует со своего effectiveFrom).
    Future<void> insert(DailyRateHistoryCompanion entry) =>
        _db.into(_db.dailyRateHistory).insert(entry);
}
