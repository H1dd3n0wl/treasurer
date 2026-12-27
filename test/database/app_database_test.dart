import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/database/seed.dart';

/// Тесты схемы БД v1: сид-данные, внешние ключи, мягкое удаление,
/// уникальность начислений и key-value настройки (SPEC 3, 4.2, 7).
void main() {
    late AppDatabase db;
    const uuid = Uuid();

    setUp(() {
        db = AppDatabase(executor: NativeDatabase.memory());
    });

    tearDown(() async {
        await db.close();
    });

    group('сид-данные при первом запуске', () {
        test('создаётся ровно один основной, один буфер и один обычный счёт', () async {
            final accounts = await db.accountsDao.getAllLive();

            expect(accounts, hasLength(3));
            expect(accounts.where((a) => a.kind == 'main'), hasLength(1));
            expect(accounts.where((a) => a.kind == 'buffer'), hasLength(1));
            expect(accounts.where((a) => a.kind == 'regular'), hasLength(1));
        });

        test('создаётся 15 расходных и 4 доходные встроенные категории', () async {
            final categories = await db.categoriesDao.getAllLive();

            expect(categories, hasLength(19));
            expect(categories.where((c) => c.kind == 'expense'), hasLength(15));
            expect(categories.where((c) => c.kind == 'income'), hasLength(4));
            expect(categories.every((c) => c.isBuiltIn), isTrue);
        });

        test('повторный вызов сида не дублирует данные', () async {
            await seedIfEmpty(db);

            final accounts = await db.accountsDao.getAllLive();
            final categories = await db.categoriesDao.getAllLive();

            expect(accounts, hasLength(3));
            expect(categories, hasLength(19));
        });
    });

    group('внешние ключи', () {
        test('операция по несуществующему счёту отвергается', () async {
            final main =
                (await db.accountsDao.getAllLive()).firstWhere((a) => a.kind == 'main');
            final now = DateTime.now().millisecondsSinceEpoch;

            await expectLater(
                db.transactionsDao.insert(
                    TransactionsCompanion.insert(
                        id: uuid.v4(),
                        type: 'expense',
                        amount: 10000,
                        accountId: 'no-such-account',
                        date: now,
                        createdAt: now,
                        updatedAt: now,
                    ),
                ),
                throwsA(anything),
            );

            // Контроль: с существующим счётом вставка проходит.
            await db.transactionsDao.insert(
                TransactionsCompanion.insert(
                    id: uuid.v4(),
                    type: 'expense',
                    amount: 10000,
                    accountId: main.id,
                    date: now,
                    createdAt: now,
                    updatedAt: now,
                ),
            );
            final all = await db.transactionsDao.getAllLive();
            expect(all, hasLength(1));
        });
    });

    group('мягкое удаление', () {
        test('удалённый счёт скрыт из списка, но доступен по id', () async {
            final target = (await db.accountsDao.getAllLive()).first;
            final now = DateTime.now().millisecondsSinceEpoch;

            await db.accountsDao.softDelete(target.id, timestampMs: now);

            final live = await db.accountsDao.getAllLive();
            expect(live, hasLength(2));

            final byId = await db.accountsDao.getById(target.id);
            expect(byId, isNotNull);
            expect(byId!.deletedAt, isNotNull);
        });
    });

    group('key-value настройки', () {
        test('значение записывается и перезаписывается', () async {
            await db.settingsDao.setValue('negativeThreshold', '-300000');
            expect(await db.settingsDao.getValue('negativeThreshold'), '-300000');

            await db.settingsDao.setValue('negativeThreshold', '0');
            expect(await db.settingsDao.getValue('negativeThreshold'), '0');
        });

        test('несуществующий ключ возвращает null', () async {
            expect(await db.settingsDao.getValue('no-such-key'), isNull);
        });
    });

    group('история дневной нормы', () {
        test('возвращается норма, действующая на указанную дату', () async {
            final day1 = DateTime(2026, 12, 1).millisecondsSinceEpoch;
            final day2 = DateTime(2026, 12, 15).millisecondsSinceEpoch;
            final check = DateTime(2026, 12, 20).millisecondsSinceEpoch;

            await db.dailyRateDao.insert(
                DailyRateHistoryCompanion.insert(
                    id: uuid.v4(),
                    rate: 50000,
                    effectiveFrom: day1,
                    createdAt: day1,
                    updatedAt: day1,
                ),
            );
            await db.dailyRateDao.insert(
                DailyRateHistoryCompanion.insert(
                    id: uuid.v4(),
                    rate: 70000,
                    effectiveFrom: day2,
                    createdAt: day2,
                    updatedAt: day2,
                ),
            );

            // До смены нормы действует первая, в день смены и позже — вторая.
            expect((await db.dailyRateDao.getEffectiveAt(day1))!.rate, 50000);
            expect(
                (await db.dailyRateDao
                        .getEffectiveAt(DateTime(2026, 12, 10).millisecondsSinceEpoch))!
                    .rate,
                50000,
            );
            expect((await db.dailyRateDao.getEffectiveAt(day2))!.rate, 70000);
            expect((await db.dailyRateDao.getEffectiveAt(check))!.rate, 70000);
        });

        test('до первой записи нормы возвращается null', () async {
            expect(
                await db.dailyRateDao.getEffectiveAt(
                    DateTime(2026, 1, 1).millisecondsSinceEpoch,
                ),
                isNull,
            );
        });
    });

    group('начисления и уникальный индекс', () {
        TransactionsCompanion accrual(String accountId, int day) {
            return TransactionsCompanion.insert(
                id: uuid.v4(),
                type: 'accrual',
                amount: 50000,
                accountId: accountId,
                date: day,
                accrualDate: Value(day),
                createdAt: day,
                updatedAt: day,
            );
        }

        test('два живых начисления за один день невозможны', () async {
            final main =
                (await db.accountsDao.getAllLive()).firstWhere((a) => a.kind == 'main');
            final day = DateTime(2026, 12, 10).millisecondsSinceEpoch;

            await db.transactionsDao.insert(accrual(main.id, day));

            await expectLater(
                db.transactionsDao.insert(accrual(main.id, day)),
                throwsA(anything),
            );
        });

        test('после мягкого удаления начисления день освобождается', () async {
            final main =
                (await db.accountsDao.getAllLive()).firstWhere((a) => a.kind == 'main');
            final day = DateTime(2026, 12, 10).millisecondsSinceEpoch;

            final first = accrual(main.id, day);
            await db.transactionsDao.insert(first);
            await db.transactionsDao.softDelete(first.id.value, timestampMs: day);

            // Повторная вставка за тот же день должна пройти.
            await db.transactionsDao.insert(accrual(main.id, day));
            expect(await db.transactionsDao.getLastAccrualDate(), day);
        });

        test('getLastAccrualDate возвращает позднейшее начисление', () async {
            final main =
                (await db.accountsDao.getAllLive()).firstWhere((a) => a.kind == 'main');
            final day1 = DateTime(2026, 12, 1).millisecondsSinceEpoch;
            final day2 = DateTime(2026, 12, 2).millisecondsSinceEpoch;

            expect(await db.transactionsDao.getLastAccrualDate(), isNull);

            await db.transactionsDao.insert(accrual(main.id, day1));
            await db.transactionsDao.insert(accrual(main.id, day2));

            expect(await db.transactionsDao.getLastAccrualDate(), day2);
        });
    });
}
