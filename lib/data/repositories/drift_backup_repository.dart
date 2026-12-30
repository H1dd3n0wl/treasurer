import 'dart:convert';
import 'dart:io';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/database/seed.dart';
import 'package:treasurer/data/repositories/drift_settings_repository.dart';
import 'package:treasurer/domain/repositories/backup_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

import 'package:treasurer/data/export/csv_exporter.dart';
import 'package:treasurer/data/export/export_files.dart';
import 'package:treasurer/data/export/json_backup_codec.dart';

/// Реализация экспорта и бэкапа поверх drift + файловой системы (SPEC 8).
class DriftBackupRepository implements BackupRepository {
    DriftBackupRepository(this._db, this._transactions);

    final AppDatabase _db;
    final TransactionsRepository _transactions;

    final _codec = const JsonBackupCodec();
    final _csv = const CsvExporter();

    @override
    Future<String> exportCsv() async {
        final operations = await _transactions.getAllLive();
        final accounts = await _db.accountsDao.getAllIncludingDeleted();
        final categories = await _db.categoriesDao.getAllIncludingDeleted();
        final accountNames = {for (final a in accounts) a.id: a.name};
        final categoryNames = {for (final c in categories) c.id: c.name};

        final content = _csv.build(
            operations: operations,
            accountNames: accountNames,
            categoryNames: categoryNames,
        );
        return _csv.write(content);
    }

    @override
    Future<String> createBackup() async {
        final json = await collectBackupData();

        final dir = await exportsDirectory();
        final fileName = timestampedFileName(
            prefix: 'treasurer_backup',
            at: DateTime.now(),
            extension: 'json',
        );
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsString(_codec.encode(json), encoding: utf8);
        return file.path;
    }

    /// Полный дамп данных для бэкапа (SPEC 8.2): все таблицы, ВКЛЮЧАЯ
    /// мягко удалённые записи — восстановление не должно терять данные.
    /// Отделён от файловой записи, чтобы тестироваться без path_provider.
    Future<Map<String, dynamic>> collectBackupData() async {
        final accounts = await _db.accountsDao.getAllIncludingDeleted();
        final categories = await _db.categoriesDao.getAllIncludingDeleted();
        final transactions = await _db.transactionsDao.getAllIncludingDeleted();
        final rates = await _db.dailyRateDao.getAll();
        final settings = await _db.settingsDao.getAll();
        return _codec.build(
            schemaVersion: _db.schemaVersion,
            accounts: accounts,
            categories: categories,
            transactions: transactions,
            rates: rates,
            settings: settings,
            exportedAt: DateTime.now(),
        );
    }

    @override
    Future<RestoreSummary> restore(String filePath) async {
        final content = await File(filePath).readAsString();
        return restoreFromContent(content);
    }

    @override
    Future<RestoreSummary> restoreFromContent(String content) async {
        final Map<String, dynamic> backup;
        try {
            backup = _codec.decode(content);
        } on FormatException {
            throw const DomainException('Файл повреждён: это не JSON');
        }
        if (backup['app'] != 'treasurer') {
            throw const DomainException('Это бэкап другого приложения');
        }
        final version = _toInt(backup['schemaVersion'] ?? 0);
        if (version > _db.schemaVersion) {
            throw const DomainException(
                'Бэкап создан в более новой версии приложения',
            );
        }
        final accountRows = [
            for (final item in _asList(backup['accounts'])) _accountRow(item),
        ];
        final categoryRows = [
            for (final item in _asList(backup['categories'])) _categoryRow(item),
        ];
        final transactionRows = [
            for (final item in _asList(backup['transactions'])) _transactionRow(item),
        ];
        final rateRows = [
            for (final item in _asList(backup['dailyRateHistory'])) _rateRow(item),
        ];
        final settingRows = [
            for (final item in _asList(backup['settings']))
                AppSettingRow(
                    key: item['key'] as String,
                    value: item['value'] as String,
                ),
        ];

        // Полная замена данных в одной транзакции (SPEC 8.2).
        // Порядок: сначала дочерние таблицы, потом родительские.
        await _db.transaction(() async {
            await _db.batch((batch) {
                batch.deleteAll(_db.transactions);
                batch.deleteAll(_db.dailyRateHistory);
                batch.deleteAll(_db.appSettings);
                batch.deleteAll(_db.categories);
                batch.deleteAll(_db.accounts);
                batch.insertAll(_db.accounts, accountRows);
                batch.insertAll(_db.categories, categoryRows);
                batch.insertAll(_db.transactions, transactionRows);
                batch.insertAll(_db.dailyRateHistory, rateRows);
                batch.insertAll(_db.appSettings, settingRows);
            });
        });
        // Массовая замена таблиц — сжимаем файл БД (SPEC 13).
        await _db.vacuum();

        return RestoreSummary(
            schemaVersion: version,
            accountCount: accountRows.length,
            categoryCount: categoryRows.length,
            transactionCount: transactionRows.length,
        );
    }

    /// Полный сброс к состоянию первого запуска (SPEC 7, решение
    /// владельца от 29.12): одна транзакция — удаление всех операций,
    /// счетов, категорий, истории нормы и настроек; засев стартовых
    /// счетов и встроенных категорий; порог — 0, дата начала начислений
    /// — не задана (окно начнётся от нового дня создания счетов).
    /// Уведомления — пользовательское предпочтение, сохраняем.
    @override
    Future<RestoreSummary> resetToSeed() async {
        final notifications = await _db.settingsDao.getValue(
            DriftSettingsRepository.keyNotificationsEnabled,
        );
        final now = DateTime.now().millisecondsSinceEpoch;
        final accountRows = seedAccountRows(nowMs: now);
        final categoryRows = seedCategoryRows(nowMs: now);

        // Порядок как в restoreFromContent: сначала дочерние таблицы,
        // потом родительские — всё в одной транзакции.
        await _db.transaction(() async {
            await _db.batch((batch) {
                batch.deleteAll(_db.transactions);
                batch.deleteAll(_db.dailyRateHistory);
                batch.deleteAll(_db.appSettings);
                batch.deleteAll(_db.categories);
                batch.deleteAll(_db.accounts);
                batch.insertAll(_db.accounts, accountRows);
                batch.insertAll(_db.categories, categoryRows);
                batch.insertAll(_db.appSettings, [
                    AppSettingsCompanion.insert(
                        key: DriftSettingsRepository.keyNegativeThreshold,
                        value: '0',
                    ),
                    if (notifications != null)
                        AppSettingsCompanion.insert(
                            key: DriftSettingsRepository.keyNotificationsEnabled,
                            value: notifications,
                        ),
                ]);
            });
        });
        // Массовое удаление всех таблиц — сжимаем файл БД (SPEC 13).
        await _db.vacuum();

        return RestoreSummary(
            schemaVersion: _db.schemaVersion,
            accountCount: accountRows.length,
            categoryCount: categoryRows.length,
            transactionCount: 0,
        );
    }

    List<Map<String, dynamic>> _asList(Object? value) =>
            (value as List<Object?>? ?? [])
                    .whereType<Map>()
                    .map((item) => Map<String, dynamic>.from(item))
                    .toList();

    int _toInt(Object? value) => (value as num? ?? 0).toInt();
    bool _toBool(Object? value) => value == true || value == 1;

    AccountRow _accountRow(Map<String, dynamic> j) => AccountRow(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: j['kind'] as String,
        icon: j['icon'] as String,
        color: _toInt(j['color']),
        initialBalance: _toInt(j['initialBalance']),
        currencyCode: j['currencyCode'] as String? ?? 'BYN',
        sortOrder: _toInt(j['sortOrder']),
        createdAt: _toInt(j['createdAt']),
        updatedAt: _toInt(j['updatedAt']),
        deletedAt: j['deletedAt'] as int?,
    );

    CategoryRow _categoryRow(Map<String, dynamic> j) => CategoryRow(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: j['kind'] as String,
        icon: j['icon'] as String,
        color: _toInt(j['color']),
        isBuiltIn: _toBool(j['isBuiltIn']),
        isHidden: _toBool(j['isHidden']),
        sortOrder: _toInt(j['sortOrder']),
        createdAt: _toInt(j['createdAt']),
        updatedAt: _toInt(j['updatedAt']),
        deletedAt: j['deletedAt'] as int?,
    );

    TransactionRow _transactionRow(Map<String, dynamic> j) => TransactionRow(
        id: j['id'] as String,
        type: j['type'] as String,
        amount: _toInt(j['amount']),
        accountId: j['accountId'] as String,
        accountToId: j['accountToId'] as String?,
        amountTo: j['amountTo'] as int?,
        categoryId: j['categoryId'] as String?,
        date: _toInt(j['date']),
        accrualDate: j['accrualDate'] as int?,
        note: j['note'] as String?,
        createdAt: _toInt(j['createdAt']),
        updatedAt: _toInt(j['updatedAt']),
        deletedAt: j['deletedAt'] as int?,
    );

    DailyRateRow _rateRow(Map<String, dynamic> j) => DailyRateRow(
        id: j['id'] as String,
        rate: _toInt(j['rate']),
        effectiveFrom: _toInt(j['effectiveFrom']),
        createdAt: _toInt(j['createdAt']),
        updatedAt: _toInt(j['updatedAt']),
    );
}
