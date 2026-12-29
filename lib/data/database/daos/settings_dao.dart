import 'package:treasurer/data/database/app_database.dart';

/// DAO для key-value настроек приложения (SPEC 3.2).
///
/// Значения хранятся строками; типизация — на уровне SettingsRepository
/// (домен, этап 4 SPEC).
class SettingsDao {
    SettingsDao(this._db);

    final AppDatabase _db;

    /// Значение по ключу или null, если настройки ещё нет.
    Future<String?> getValue(String key) async {
        final row = await (_db.select(_db.appSettings)
              ..where((tbl) => tbl.key.equals(key)))
            .getSingleOrNull();
        return row?.value;
    }

    /// Все настройки (для бэкапа, SPEC 8.2).
    Future<List<AppSettingRow>> getAll() => _db.select(_db.appSettings).get();

    /// Записывает значение, перезаписывая существующее.
    Future<void> setValue(String key, String value) {
        return _db.into(_db.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: key, value: value),
        );
    }
}
