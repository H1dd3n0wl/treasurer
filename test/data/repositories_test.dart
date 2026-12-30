import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/repositories/drift_accounts_repository.dart';
import 'package:treasurer/data/repositories/drift_balance_repository.dart';
import 'package:treasurer/data/repositories/drift_categories_repository.dart';
import 'package:treasurer/data/repositories/drift_daily_rate_repository.dart';
import 'package:treasurer/data/repositories/drift_settings_repository.dart';
import 'package:treasurer/data/repositories/drift_transactions_repository.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/save_category.dart';
import 'package:treasurer/domain/usecases/save_expense.dart';

/// Интеграционные тесты drift-репозиториев на in-memory БД (SPEC 11):
/// маппинг строк ↔ домен, CRUD, мягкое удаление, настройки и балансы.
void main() {
    late AppDatabase db;
    late DriftAccountsRepository accounts;
    late DriftCategoriesRepository categories;
    late DriftTransactionsRepository transactions;
    late DriftDailyRateRepository rates;
    late DriftSettingsRepository settings;
    late DriftBalanceRepository balance;

    setUp(() {
        db = AppDatabase(executor: NativeDatabase.memory());
        accounts = DriftAccountsRepository(db);
        categories = DriftCategoriesRepository(db);
        transactions = DriftTransactionsRepository(db);
        rates = DriftDailyRateRepository(db);
        settings = DriftSettingsRepository(db);
        balance = DriftBalanceRepository(accounts, transactions);
    });

    tearDown(() async {
        await db.close();
    });

    Account newAccount({
        String id = 'acc-test',
        AccountKind kind = AccountKind.regular,
        int initialMinor = 0,
        String name = 'Тестовый счёт',
    }) =>
        Account(
            id: id,
            name: name,
            kind: kind,
            icon: 'payments',
            color: 0xFF90A4AE,
            initialBalanceMinor: initialMinor,
            sortOrder: 10,
            createdAtMs: DateTime(2026, 1, 1).millisecondsSinceEpoch,
        );

    group('счета (доменный репозиторий)', () {
        test('сид-данные видны через доменные сущности', () async {
            final all = await accounts.getAllLive();
            expect(all, hasLength(3));

            final main = await accounts.getMain();
            expect(main.kind, AccountKind.main);
            expect((await accounts.getBuffer()).kind, AccountKind.buffer);
        });

        test('add → getById → update → softDelete', () async {
            await accounts.add(
                newAccount(id: 'card', name: 'Карта', initialMinor: 50000),
            );

            final loaded = await accounts.getById('card');
            expect(loaded, isNotNull);
            expect(loaded!.name, 'Карта');
            expect(loaded.initialBalanceMinor, 50000);
            expect(loaded.kind, AccountKind.regular);

            await accounts.update(newAccount(
                id: 'card',
                name: 'Карта обновлённая',
                initialMinor: 60000,
            ));
            final updated = await accounts.getById('card');
            expect(updated!.name, 'Карта обновлённая');
            expect(updated.initialBalanceMinor, 60000);

            await accounts.softDelete('card', at: DateTime(2026, 1, 2));
            // Мягкое удаление: из живого списка пропал, но по id доступен.
            expect(
                (await accounts.getAllLive()).where((a) => a.id == 'card'),
                isEmpty,
            );
            expect(await accounts.getById('card'), isNotNull);
        });

        test('getMain бросает DomainException, если основной счёт удалён', () async {
            final main = await accounts.getMain();
            await accounts.softDelete(main.id, at: DateTime.now());

            expect(
                () => accounts.getMain(),
                throwsA(isA<DomainException>()),
            );
        });
    });

    group('категории (доменный репозиторий)', () {
        test('сид-категории по типам, enum маппится', () async {
            final expense = await categories.getByKind(CategoryKind.expense);
            final income = await categories.getByKind(CategoryKind.income);

            expect(expense, hasLength(15));
            expect(income, hasLength(4));
            expect(expense.every((c) => c.kind == CategoryKind.expense), isTrue);
            expect(expense.every((c) => c.isBuiltIn), isTrue);
        });

        test('воскрешение удалённой категории при создании с тем же именем (PRD 6.3)', () async {
            final saveCategory = SaveCategory(
                categoriesRepository: categories,
            );

            await saveCategory.call(
                name: 'Кофе',
                kind: CategoryKind.expense,
                color: 0xFF123456,
            );
            final created = (await categories.getAllLive())
                .firstWhere((c) => c.name == 'Кофе');

            await categories.softDelete(
                created.id,
                at: DateTime(2026, 12, 12),
            );
            expect(
                (await categories.getAllLive()).where((c) => c.name == 'Кофе'),
                isEmpty,
            );

            // Создание категории с тем же именом воскрешает удалённую:
            // пометка удаления снимается, применяется новый цвет.
            await saveCategory.call(
                name: 'Кофе',
                kind: CategoryKind.expense,
                color: 0xFF654321,
            );
            final live = (await categories.getAllLive())
                .where((c) => c.name == 'Кофе')
                .toList();
            expect(live, hasLength(1));
            expect(live.single.color, 0xFF654321);
            expect(live.single.deletedAt, isNull);
            // Дубля записи не появилось — ровно одна категория с этим именем.
            expect(
                (await categories.getAllIncludingDeleted())
                    .where((c) => c.name == 'Кофе'),
                hasLength(1),
            );
        });
    });

    group('операции (доменный репозиторий)', () {
        test('add и getById сохраняют все поля', () async {
            final main = await accounts.getMain();
            final category = (await categories.getByKind(CategoryKind.expense)).first;

            final operation = TxOperation(
                id: 'op-1',
                type: OperationType.expense,
                amountMinor: 12345,
                accountId: main.id,
                categoryId: category.id,
                dateMs: DateTime(2026, 12, 10, 12, 30).millisecondsSinceEpoch,
                note: 'кофе с пирожным',
            );
            await transactions.add(operation);

            final loaded = await transactions.getById('op-1');
            expect(loaded!.type, OperationType.expense);
            expect(loaded.amountMinor, 12345);
            expect(loaded.categoryId, category.id);
            expect(loaded.note, 'кофе с пирожным');
            expect(loaded.accountToId, isNull);
        });

        test('update может очистить nullable-поле', () async {
            final main = await accounts.getMain();
            await transactions.add(TxOperation(
                id: 'op-2',
                type: OperationType.expense,
                amountMinor: 1000,
                accountId: main.id,
                dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                note: 'был комментарий',
            ));

            await transactions.update(TxOperation(
                id: 'op-2',
                type: OperationType.expense,
                amountMinor: 1000,
                accountId: main.id,
                dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                note: null,
            ));

            final loaded = await transactions.getById('op-2');
            expect(loaded!.note, isNull);
        });

        test('hasAnyForAccount считает только живые операции (решение 30.12)', () async {
            final main = await accounts.getMain();
            final category =
                (await categories.getByKind(CategoryKind.expense)).first;
            expect(await transactions.hasAnyForAccount(main.id), isFalse);

            await transactions.add(TxOperation(
                id: 'op-x',
                type: OperationType.expense,
                amountMinor: 1000,
                accountId: main.id,
                categoryId: category.id,
                dateMs: DateTime.now().millisecondsSinceEpoch,
            ));
            expect(await transactions.hasAnyForAccount(main.id), isTrue);

            // Мягко удалённая операция счёт больше не «занимает»:
            // удаление счёта само мягкое, FK не нарушаются.
            await transactions.softDelete('op-x', at: DateTime.now());
            expect(await transactions.hasAnyForAccount(main.id), isFalse);
        });

        group('SQL-лимиты дашборда (SPEC 13)', () {
            test('getRecentLive: последние N, от новых к старым', () async {
                final main = await accounts.getMain();
                final cat =
                    (await categories.getByKind(CategoryKind.expense)).first;
                final base = DateTime(2026, 12, 30);
                for (final entry in <String, DateTime>{
                    'op-1': base.add(const Duration(hours: 10)),
                    'op-2': base.add(const Duration(hours: 11)),
                    'op-3': base.add(const Duration(hours: 12)),
                }.entries) {
                    await transactions.add(TxOperation(
                        id: entry.key,
                        type: OperationType.expense,
                        amountMinor: 100,
                        accountId: main.id,
                        categoryId: cat.id,
                        dateMs: entry.value.millisecondsSinceEpoch,
                    ));
                }

                final recent = await transactions.getRecentLive(limit: 2);
                expect(recent.map((op) => op.id), ['op-3', 'op-2']);
            });

            test('sumExpenses: только расходы интервала, удалённые не считаются',
                () async {
                final main = await accounts.getMain();
                final expenseCat =
                    (await categories.getByKind(CategoryKind.expense)).first;
                final incomeCat =
                    (await categories.getByKind(CategoryKind.income)).first;

                Future<void> add(
                    String id,
                    OperationType type,
                    int amountMinor,
                    DateTime date,
                ) =>
                    transactions.add(TxOperation(
                        id: id,
                        type: type,
                        amountMinor: amountMinor,
                        accountId: main.id,
                        categoryId: type == OperationType.income
                            ? incomeCat.id
                            : expenseCat.id,
                        dateMs: date.millisecondsSinceEpoch,
                    ));

                final dayStart = DateTime(2026, 12, 30);
                final nextDayStart = DateTime(2026, 12, 31);
                await add('old', OperationType.expense, 100,
                    DateTime(2026, 12, 29));
                // Ровно fromMsInclusive — считается.
                await add('in-day', OperationType.expense, 200, dayStart);
                await add('mid-day', OperationType.expense, 300,
                    DateTime(2026, 12, 30, 18));
                await add(
                    'income',
                    OperationType.income,
                    500,
                    DateTime(2026, 12, 30, 12),
                );
                // Ровно toMsExclusive — НЕ считается.
                await add('boundary', OperationType.expense, 999, nextDayStart);

                final sum = await transactions.sumExpenses(
                    fromMsInclusive: dayStart.millisecondsSinceEpoch,
                    toMsExclusive: nextDayStart.millisecondsSinceEpoch,
                );
                expect(sum, 500);

                // Мягко удалённая операция исключается из суммы.
                await transactions.softDelete(
                    'mid-day',
                    at: DateTime(2026, 12, 30, 20),
                );
                final afterDelete = await transactions.sumExpenses(
                    fromMsInclusive: dayStart.millisecondsSinceEpoch,
                    toMsExclusive: nextDayStart.millisecondsSinceEpoch,
                );
                expect(afterDelete, 200);
            });
        });

        test('hasAnyForCategory учитывает мягко удалённые операции (PRD 6.3)', () async {
            final main = await accounts.getMain();
            final category =
                (await categories.getByKind(CategoryKind.expense)).first;
            expect(await transactions.hasAnyForCategory(category.id), isFalse);

            await transactions.add(TxOperation(
                id: 'op-c',
                type: OperationType.expense,
                amountMinor: 1000,
                accountId: main.id,
                categoryId: category.id,
                dateMs: DateTime.now().millisecondsSinceEpoch,
            ));
            expect(await transactions.hasAnyForCategory(category.id), isTrue);

            // Даже удалённые операции сохраняют ссылку на категорию:
            // физическое удаление строки нарушило бы внешний ключ.
            await transactions.softDelete('op-c', at: DateTime.now());
            expect(await transactions.hasAnyForCategory(category.id), isTrue);
        });

        test('операции не принимают мягко удалённый счёт (SPEC 3.4)', () async {
            final saveExpense = SaveExpense(
                transactionsRepository: transactions,
                categoriesRepository: categories,
                accountsRepository: accounts,
            );
            final category =
                (await categories.getByKind(CategoryKind.expense)).first;

            await accounts.add(newAccount(id: 'dead', name: 'Закрытая карта'));
            await accounts.softDelete('dead', at: DateTime(2026, 1, 2));

            // getById возвращает и удалённые, но домен обязан отвергнуть.
            expect(await accounts.getById('dead'), isNotNull);
            await expectLater(
                saveExpense.call(
                    amountMinor: 1000,
                    accountId: 'dead',
                    categoryId: category.id,
                ),
                throwsA(isA<DomainException>()),
            );
            expect(await transactions.hasAnyForAccount('dead'), isFalse);
        });

        test('день освобождается после мягкого удаления начисления', () async {
            final main = await accounts.getMain();
            final day = DateTime(2026, 12, 5);
            final dayMs = localMidnightMs(day);

            final accrual = TxOperation(
                id: 'acc-1',
                type: OperationType.accrual,
                amountMinor: 70000,
                accountId: main.id,
                dateMs: dayMs,
                accrualDateMs: dayMs,
            );
            await transactions.add(accrual);
            expect((await transactions.getAllLive()), hasLength(1));

            await transactions.softDelete('acc-1', at: DateTime(2026, 12, 6));
            expect((await transactions.getAllLive()), isEmpty);

            // День освободился: алгоритм создаёт начисление с НОВЫМ id
            // (мягко удалённая строка остаётся в БД с тем же id навсегда).
            await transactions.add(TxOperation(
                id: 'acc-1-b',
                type: OperationType.accrual,
                amountMinor: 70000,
                accountId: main.id,
                dateMs: dayMs,
                accrualDateMs: dayMs,
            ));
            expect((await transactions.getAllLive()), hasLength(1));
        });
    });

    group('дневная норма', () {
        test('addRate, getEffectiveAt, getHistory', () async {
            await rates.addRate(
                rateMinor: 50000,
                effectiveFrom: DateTime(2026, 12, 1),
            );
            await rates.addRate(
                rateMinor: 70000,
                effectiveFrom: DateTime(2026, 12, 15),
            );

            expect(
                (await rates.getEffectiveAt(DateTime(2026, 12, 10)))!.rateMinor,
                50000,
            );
            expect(
                (await rates.getEffectiveAt(DateTime(2026, 12, 20)))!.rateMinor,
                70000,
            );
            expect(await rates.getEffectiveAt(DateTime(2026, 11, 1)), isNull);
            expect(await rates.getHistory(), hasLength(2));
        });
    });

    group('настройки', () {
        test('значения по умолчанию и перезапись', () async {
            expect(await settings.getNegativeThresholdMinor(), 0);
            expect(await settings.getNotificationsEnabled(), isTrue);
            expect(await settings.getLastNegativeAlertDay(), isNull);

            await settings.setNegativeThresholdMinor(300000);
            await settings.setNotificationsEnabled(false);
            await settings.setLastNegativeAlertDay(DateTime(2026, 12, 10, 18, 0));

            expect(await settings.getNegativeThresholdMinor(), 300000);
            expect(await settings.getNotificationsEnabled(), isFalse);
            // День нормализуется к полуночи.
            expect(await settings.getLastNegativeAlertDay(), DateTime(2026, 12, 10));
        });
    });

    group('балансы (DriftBalanceRepository)', () {
        test('snapshot соответствует формуле на живых данных', () async {
            final main = await accounts.getMain();
            final buffer = await accounts.getBuffer();
            final expenseCategory =
                (await categories.getByKind(CategoryKind.expense)).first;
            final incomeCategory =
                (await categories.getByKind(CategoryKind.income)).first;
            final t = DateTime(2026, 12, 10).millisecondsSinceEpoch;

            // +700 начисление, −300 расход с буфера, +1000 доход в основной,
            // +200 перевод буфер→основной (суммы в копейках ×100).
            await transactions.add(TxOperation(
                id: 'a1',
                type: OperationType.accrual,
                amountMinor: 70000,
                accountId: main.id,
                dateMs: t,
                accrualDateMs: t,
            ));
            await transactions.add(TxOperation(
                id: 'e1',
                type: OperationType.expense,
                amountMinor: 30000,
                accountId: buffer.id,
                categoryId: expenseCategory.id,
                dateMs: t,
            ));
            await transactions.add(TxOperation(
                id: 'i1',
                type: OperationType.income,
                amountMinor: 100000,
                accountId: main.id,
                categoryId: incomeCategory.id,
                dateMs: t,
            ));
            await transactions.add(TxOperation(
                id: 'tr1',
                type: OperationType.transfer,
                amountMinor: 20000,
                accountId: buffer.id,
                accountToId: main.id,
                amountToMinor: 20000,
                dateMs: t,
            ));

            final snapshot = await balance.snapshot();

            // Локальный: 700 − 300 + 1000 + 200 = 1600.
            expect(snapshot.localBalanceMinor, 160000);
            // Основной: 700 + 1000 + 200.
            expect(snapshot.balanceOf(main.id), 190000);
            // Буфер: −300 − 200.
            expect(snapshot.balanceOf(buffer.id), -50000);
        });
    });
}
