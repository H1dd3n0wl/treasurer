import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/export/csv_exporter.dart';
import 'package:treasurer/data/export/json_backup_codec.dart';
import 'package:treasurer/data/repositories/drift_backup_repository.dart';
import 'package:treasurer/data/repositories/drift_settings_repository.dart';
import 'package:treasurer/data/repositories/drift_transactions_repository.dart';
import 'package:treasurer/domain/entities/operation.dart';

/// Тесты экспорта CSV и бэкапа/восстановления JSON (PRD 6.5, SPEC 8).
void main() {
    group('CsvExporter.build', () {
        const exporter = CsvExporter();

        test('BOM, заголовок и типы по-русски', () {
            final csv = exporter.build(
                operations: const [],
                accountNames: const {},
                categoryNames: const {},
            );
            expect(csv.startsWith('\uFEFF'), isTrue);
            expect(csv.contains('Дата;Тип;Сумма;Счёт;Категория;Комментарий'), isTrue);
        });

        test('перевод показывает оба счёта, начисление без категории', () {
            final csv = exporter.build(
                operations: [
                    TxOperation(
                        id: 'tr',
                        type: OperationType.transfer,
                        amountMinor: 50000,
                        accountId: 'b',
                        accountToId: 'm',
                        dateMs: DateTime(2026, 12, 10, 14, 30).millisecondsSinceEpoch,
                    ),
                    TxOperation(
                        id: 'ac',
                        type: OperationType.accrual,
                        amountMinor: 70000,
                        accountId: 'm',
                        dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                    ),
                ],
                accountNames: const {'m': 'Основной', 'b': 'Буфер'},
                categoryNames: const {},
            );

            expect(csv, contains('перевод;500,00;Буфер → Основной'));
            expect(csv, contains('начисление;700,00;Основной;;'));
            // Категория у перевода пустая.
            expect(csv.contains('перевод;500,00;Буфер → Основной;;'), isTrue);
        });

        test('комментарий с точкой с запятой экранируется кавычками', () {
            final csv = exporter.build(
                operations: [
                    TxOperation(
                        id: 'e',
                        type: OperationType.expense,
                        amountMinor: 12345,
                        accountId: 'm',
                        categoryId: 'c',
                        dateMs: 0,
                        note: 'кофе; десерт',
                    ),
                ],
                accountNames: const {'m': 'Основной'},
                categoryNames: const {'c': 'Кафе'},
            );
            expect(csv, contains('"кофе; десерт"'));
        });
    });

    group('JSON бэкап и восстановление', () {
        late AppDatabase db;
        late DriftBackupRepository backup;
        late DriftTransactionsRepository transactions;

        setUp(() {
            db = AppDatabase(executor: NativeDatabase.memory());
            backup = DriftBackupRepository(db, DriftTransactionsRepository(db));
            transactions = DriftTransactionsRepository(db);
        });

        tearDown(() async {
            await db.close();
        });

        test('roundtrip: восстановление возвращает исходное состояние', () async {
            final main = (await db.accountsDao.getAllLive()).firstWhere(
                (a) => a.kind == 'main',
            );
            final category = (await db.categoriesDao.getAllLive()).first;

            // Добавляем операцию — она попадёт в бэкап.
            await transactions.add(
                TxOperation(
                    id: 'op-1',
                    type: OperationType.expense,
                    amountMinor: 12345,
                    accountId: main.id,
                    categoryId: category.id,
                    dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                    note: 'тест',
                ),
            );

            final accounts = await db.accountsDao.getAllIncludingDeleted();
            final categories = await db.categoriesDao.getAllIncludingDeleted();
            final operations = await db.transactionsDao.getAllIncludingDeleted();
            final rates = await db.dailyRateDao.getAll();
            final settings = await db.settingsDao.getAll();

            final json = const JsonBackupCodec().build(
                schemaVersion: 1,
                accounts: accounts,
                categories: categories,
                transactions: operations,
                rates: rates,
                settings: settings,
                exportedAt: DateTime(2026, 12, 11),
            );
            final content = const JsonBackupCodec().encode(json);

            // Ломаем состояние: ещё операция + удаление категории.
            await transactions.add(
                TxOperation(
                    id: 'op-2',
                    type: OperationType.expense,
                    amountMinor: 99999,
                    accountId: main.id,
                    categoryId: category.id,
                    dateMs: DateTime(2026, 12, 12).millisecondsSinceEpoch,
                ),
            );
            await db.categoriesDao.softDelete(
                category.id,
                timestampMs: DateTime(2026, 12, 12).millisecondsSinceEpoch,
            );

            await backup.restoreFromContent(content);

            // Состояние вернулось к моменту бэкапа.
            final restoredOps = await db.transactionsDao.getAllIncludingDeleted();
            expect(restoredOps, hasLength(1));
            expect(restoredOps.single.id, 'op-1');
            final restoredCategory = await db.categoriesDao.getById(category.id);
            expect(restoredCategory!.deletedAt, isNull);
            expect((await db.settingsDao.getAll()), hasLength(settings.length));
        });

        test('бэкап более новой версии схемы отклоняется', () async {
            final newer = jsonEncode({
                'app': 'treasurer',
                'schemaVersion': 99,
                'accounts': [],
                'categories': [],
                'transactions': [],
                'dailyRateHistory': [],
                'settings': [],
            });

            expect(
                () => backup.restoreFromContent(newer),
                throwsA(isA<DomainException>()),
            );
        });

        test('полный дамп включает мягко удалённые операции (SPEC 8.2)', () async {
            final main = (await db.accountsDao.getAllLive()).firstWhere(
                (a) => a.kind == 'main',
            );
            final category = (await db.categoriesDao.getAllLive()).first;

            await transactions.add(
                TxOperation(
                    id: 'op-live',
                    type: OperationType.expense,
                    amountMinor: 12345,
                    accountId: main.id,
                    categoryId: category.id,
                    dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                ),
            );
            await transactions.add(
                TxOperation(
                    id: 'op-deleted',
                    type: OperationType.expense,
                    amountMinor: 999,
                    accountId: main.id,
                    categoryId: category.id,
                    dateMs: DateTime(2026, 12, 11).millisecondsSinceEpoch,
                ),
            );
            await transactions.softDelete(
                'op-deleted',
                at: DateTime(2026, 12, 12),
            );

            final data = await backup.collectBackupData();
            final dumped = (data['transactions'] as List).cast<Map>();

            // Обе операции в дампе: восстановление не должно терять
            // мягко удалённые записи.
            expect(dumped, hasLength(2));
            final deleted = dumped.firstWhere((t) => t['id'] == 'op-deleted');
            expect(deleted['deletedAt'], isNotNull);
        });
    });

    group('BackupRepository интерфейс через DriftBackupRepository', () {
        test(
            'exportCsv/createBackup требуют path_provider — покрыты '
            'интеграционно на устройстве; здесь проверяем restoreFromContent',
            () async {
                final db = AppDatabase(executor: NativeDatabase.memory());
                final backup = DriftBackupRepository(
                    db,
                    DriftTransactionsRepository(db),
                );
                final empty = jsonEncode({
                    'app': 'treasurer',
                    'schemaVersion': 1,
                    'accounts': [],
                    'categories': [],
                    'transactions': [],
                    'dailyRateHistory': [],
                    'settings': [],
                });

                final summary = await backup.restoreFromContent(empty);
                // Сида нет: полное замещение пустыми данными законно.
                expect(summary.schemaVersion, 1);
                expect(summary.accountCount, 0);
                await db.close();
            },
        );
    });

    group('Полный сброс (resetToSeed, решение владельца от 29.12)', () {
        late AppDatabase db;
        late DriftBackupRepository backup;
        late DriftTransactionsRepository transactions;

        setUp(() {
            db = AppDatabase(executor: NativeDatabase.memory());
            backup = DriftBackupRepository(db, DriftTransactionsRepository(db));
            transactions = DriftTransactionsRepository(db);
        });

        tearDown(() async {
            await db.close();
        });

        test('сброс возвращает к состоянию первого запуска', () async {
            final main = (await db.accountsDao.getAllLive()).firstWhere(
                (a) => a.kind == 'main',
            );
            final category = (await db.categoriesDao.getAllLive()).first;

            // Наполняем данными: операции (включая мягко удалённую),
            // норма, порог, дата начала начислений.
            await transactions.add(
                TxOperation(
                    id: 'op-1',
                    type: OperationType.expense,
                    amountMinor: 12345,
                    accountId: main.id,
                    categoryId: category.id,
                    dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                ),
            );
            await transactions.add(
                TxOperation(
                    id: 'op-2',
                    type: OperationType.expense,
                    amountMinor: 1,
                    accountId: main.id,
                    categoryId: category.id,
                    dateMs: DateTime(2026, 12, 11).millisecondsSinceEpoch,
                ),
            );
            await db.transactionsDao.softDelete(
                'op-2',
                timestampMs: DateTime(2026, 12, 11).millisecondsSinceEpoch,
            );
            await db.dailyRateDao.insert(
                DailyRateHistoryCompanion.insert(
                    id: 'rate-1',
                    rate: 1500,
                    effectiveFrom: DateTime(2026, 12, 1).millisecondsSinceEpoch,
                    createdAt: DateTime(2026, 12, 1).millisecondsSinceEpoch,
                    updatedAt: DateTime(2026, 12, 1).millisecondsSinceEpoch,
                ),
            );
            await db.settingsDao.setValue('negativeThreshold', '20000');
            await db.settingsDao.setValue(
                'accrualStartDate',
                DateTime(2026, 11, 5).millisecondsSinceEpoch.toString(),
            );
            await db.settingsDao.setValue(
                'lastNegativeAlertDay',
                DateTime(2026, 12, 10).millisecondsSinceEpoch.toString(),
            );

            final summary = await backup.resetToSeed();

            // Операций нет (даже мягко удалённых), нормы нет.
            expect(await db.transactionsDao.getAllIncludingDeleted(), isEmpty);
            expect(await db.dailyRateDao.getAll(), isEmpty);

            // Стартовые счета и категории на месте.
            expect(summary.accountCount, 3);
            expect(summary.categoryCount, 19);
            expect(summary.transactionCount, 0);
            final accounts = await db.accountsDao.getAllLive();
            expect(accounts, hasLength(3));
            expect(accounts.where((a) => a.kind == 'main'), hasLength(1));
            expect(accounts.where((a) => a.kind == 'buffer'), hasLength(1));
            final categories = await db.categoriesDao.getAllLive();
            expect(categories, hasLength(19));
            // Все категории — встроенные.
            expect(categories.every((c) => c.isBuiltIn), isTrue);

            // Настройки: порог 0, дата начала не задана, дата алерта
            // сброшена, уведомления — по умолчанию включены.
            final settings = DriftSettingsRepository(db);
            expect(await settings.getNegativeThresholdMinor(), 0);
            expect(await settings.getAccrualStartDate(), isNull);
            expect(await settings.getLastNegativeAlertDay(), isNull);
            expect(await settings.getNotificationsEnabled(), isTrue);
        });

        test('сброс сохраняет выключенные уведомления', () async {
            final settings = DriftSettingsRepository(db);
            await settings.setNotificationsEnabled(false);

            await backup.resetToSeed();

            expect(await settings.getNotificationsEnabled(), isFalse);
        });
    });
}
