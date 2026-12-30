import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:treasurer/data/database/daos/accounts_dao.dart';
import 'package:treasurer/data/database/daos/categories_dao.dart';
import 'package:treasurer/data/database/daos/daily_rate_dao.dart';
import 'package:treasurer/data/database/daos/settings_dao.dart';
import 'package:treasurer/data/database/daos/transactions_dao.dart';
import 'package:treasurer/data/database/seed.dart';
import 'package:treasurer/data/database/tables.dart';

part 'app_database.g.dart';

/// База данных приложения (SQLite через drift).
///
/// Схема v1 соответствует SPEC 3.2. Все изменения схемы — только через
/// миграции с увеличением schemaVersion.
@DriftDatabase(
    tables: [
        Accounts,
        Categories,
        Transactions,
        DailyRateHistory,
        AppSettings,
    ],
)
class AppDatabase extends _$AppDatabase {
    AppDatabase({QueryExecutor? executor})
        : super(executor ?? driftDatabase(name: 'treasurer'));

    // v2 (решение владельца от 30.12): удалена колонка accounts.isArchived
    // — «архивация» счетов не вошла в MVP, поле не использовалось.
    @override
    int get schemaVersion => 2;

    @override
    MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
            await m.createAll();
            // Частичный уникальный индекс: не более одного живого начисления
            // на календарный день — идемпотентность генерации начислений
            // (SPEC 4.2). Мягко удалённое начисление «освобождает» день.
            await customStatement(
                'CREATE UNIQUE INDEX idx_accruals_unique_day '
                'ON transactions (accrual_date) '
                'WHERE accrual_date IS NOT NULL AND deleted_at IS NULL',
            );
        },
        onUpgrade: (m, from, to) async {
            if (from < 2) {
                // v1 → v2: колонка is_archived не использовалась ни кодом,
                // ни UI — удаляем. DROP COLUMN требует SQLite 3.35+
                // (поставляется с sqlite3_flutter_libs).
                await customStatement(
                    'ALTER TABLE accounts DROP COLUMN is_archived',
                );
            }
        },
        beforeOpen: (details) async {
            await customStatement('PRAGMA foreign_keys = ON');
            await seedIfEmpty(this);
        },
    );

    // DAO-классы (lib/data/database/daos/) — единая точка доступа к таблицам.
    late final AccountsDao accountsDao = AccountsDao(this);
    late final CategoriesDao categoriesDao = CategoriesDao(this);
    late final TransactionsDao transactionsDao = TransactionsDao(this);
    late final DailyRateDao dailyRateDao = DailyRateDao(this);
    late final SettingsDao settingsDao = SettingsDao(this);

    /// Сжатие файла БД после массовых удалений (SPEC 13): восстановление
    /// из бэкапа и полный сброс заменяют содержимое всех таблиц —
    /// освободившиеся страницы возвращаются файлу/системе. Частые точки
    /// (регенерация начислений при каждом запуске) сознательно НЕ
    /// вызывают VACUUM: объём удалённого там мал, а операция тяжёлая.
    Future<void> vacuum() => customStatement('VACUUM');
}
