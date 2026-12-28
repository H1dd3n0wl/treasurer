import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/save_expense.dart';
import 'package:treasurer/domain/usecases/save_income.dart';
import 'package:treasurer/domain/usecases/save_transfer.dart';
import 'package:treasurer/domain/usecases/set_daily_rate.dart';
import 'package:treasurer/domain/usecases/set_negative_threshold.dart';

import 'fake_repositories.dart';

/// Тесты валидации usecases сохранения операций (PRD 5.4, 6.1; SPEC 3.4).
void main() {
    const mainAccount = Account(
        id: 'm',
        name: 'Основной',
        kind: AccountKind.main,
        icon: 'i',
        color: 0xFF000000,
        isArchived: false,
        sortOrder: 0,
        createdAtMs: 0,
    );
    const bufferAccount = Account(
        id: 'b',
        name: 'Буфер',
        kind: AccountKind.buffer,
        icon: 'i',
        color: 0xFF000000,
        initialBalanceMinor: 50000,
        isArchived: false,
        sortOrder: 1,
        createdAtMs: 0,
    );
    const regularAccount = Account(
        id: 'r1',
        name: 'Карта',
        kind: AccountKind.regular,
        icon: 'i',
        color: 0xFF000000,
        initialBalanceMinor: 100000,
        isArchived: false,
        sortOrder: 2,
        createdAtMs: 0,
    );

    const expenseCategory = Category(
        id: 'c-food',
        name: 'Продукты',
        kind: CategoryKind.expense,
        icon: 'i',
        color: 0xFF000000,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 0,
    );
    const incomeCategory = Category(
        id: 'c-salary',
        name: 'Зарплата',
        kind: CategoryKind.income,
        icon: 'i',
        color: 0xFF000000,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 0,
    );

    late FakeAccountsRepository accounts;
    late FakeCategoriesRepository categories;
    late FakeTransactionsRepository transactions;
    late FakeDailyRateRepository rates;
    late FakeSettingsRepository settings;
    late SaveExpense saveExpense;
    late SaveIncome saveIncome;
    late SaveTransfer saveTransfer;
    late SetDailyRate setRate;
    late SetNegativeThreshold setThreshold;

    setUp(() {
        accounts = FakeAccountsRepository(
            main: mainAccount,
            buffer: bufferAccount,
            others: [regularAccount],
        );
        categories = FakeCategoriesRepository([expenseCategory, incomeCategory]);
        transactions = FakeTransactionsRepository();
        rates = FakeDailyRateRepository();
        settings = FakeSettingsRepository();
        saveExpense = SaveExpense(
            transactionsRepository: transactions,
            categoriesRepository: categories,
            accountsRepository: accounts,
        );
        saveIncome = SaveIncome(
            transactionsRepository: transactions,
            categoriesRepository: categories,
            accountsRepository: accounts,
        );
        saveTransfer = SaveTransfer(
            transactionsRepository: transactions,
            accountsRepository: accounts,
        );
        setRate = SetDailyRate(dailyRateRepository: rates);
        setThreshold = SetNegativeThreshold(settingsRepository: settings);
    });

    group('SaveExpense', () {
        test('сохраняет расход с категорией и комментарием', () async {
            await saveExpense(
                amountMinor: 15000,
                accountId: 'r1',
                categoryId: 'c-food',
                note: 'обед',
            );

            final operation = transactions.operations.single;
            expect(operation.type, OperationType.expense);
            expect(operation.amountMinor, 15000);
            expect(operation.accountId, 'r1');
            expect(operation.categoryId, 'c-food');
            expect(operation.note, 'обед');
        });

        test('отклоняет нулевую сумму', () async {
            expect(
                () => saveExpense(
                    amountMinor: 0,
                    accountId: 'r1',
                    categoryId: 'c-food',
                ),
                throwsA(isA<DomainException>()),
            );
            expect(transactions.operations, isEmpty);
        });

        test('отклоняет доходную категорию', () async {
            expect(
                () => saveExpense(
                    amountMinor: 1000,
                    accountId: 'r1',
                    categoryId: 'c-salary',
                ),
                throwsA(isA<DomainException>()),
            );
        });

        test('отклоняет несуществующий счёт', () async {
            expect(
                () => saveExpense(
                    amountMinor: 1000,
                    accountId: 'no-such',
                    categoryId: 'c-food',
                ),
                throwsA(isA<DomainException>()),
            );
        });

        test('отклоняет дату в будущем (замечание с тестового запуска)', () async {
            expect(
                () => saveExpense(
                    amountMinor: 1000,
                    accountId: 'r1',
                    categoryId: 'c-food',
                    date: DateTime.now().add(const Duration(days: 2)),
                ),
                throwsA(isA<DomainException>()),
            );
            expect(transactions.operations, isEmpty);
        });

        test('сегодняшняя дата разрешена', () async {
            await saveExpense(
                amountMinor: 1000,
                accountId: 'r1',
                categoryId: 'c-food',
                date: DateTime.now(),
            );
            expect(transactions.operations, hasLength(1));
        });

        test('расход сверх остатка на не-основном счёте отклоняется '
            '(замечание владельца от 28.12)', () async {
            expect(
                () => saveExpense(
                    amountMinor: 150000, // 1500 при остатке 1000
                    accountId: 'r1',
                    categoryId: 'c-food',
                ),
                throwsA(isA<DomainException>()),
            );
            expect(transactions.operations, isEmpty);
        });

        test('расход на основном счёте может увести локальный баланс в минус',
            () async {
            await saveExpense(
                amountMinor: 100000,
                accountId: 'm',
                categoryId: 'c-food',
            );
            expect(transactions.operations, hasLength(1));
        });
    });

    group('SaveIncome', () {
        test('сохраняет доход с доходной категорией', () async {
            await saveIncome(
                amountMinor: 500000,
                accountId: 'b',
                categoryId: 'c-salary',
            );

            final operation = transactions.operations.single;
            expect(operation.type, OperationType.income);
            expect(operation.accountId, 'b');
        });

        test('отклоняет расходную категорию', () async {
            expect(
                () => saveIncome(
                    amountMinor: 1000,
                    accountId: 'b',
                    categoryId: 'c-food',
                ),
                throwsA(isA<DomainException>()),
            );
        });
    });

    group('SaveTransfer', () {
        test('буфер → основной разрешён и сохраняется', () async {
            await saveTransfer(amountMinor: 20000, fromAccountId: 'b', toAccountId: 'm');

            final operation = transactions.operations.single;
            expect(operation.type, OperationType.transfer);
            expect(operation.accountId, 'b');
            expect(operation.accountToId, 'm');
        });

        test('обычный ↔ обычный разрешён', () async {
            await saveTransfer(
                amountMinor: 10000,
                fromAccountId: 'r1',
                toAccountId: 'b',
            );
            expect(transactions.operations, hasLength(1));
        });

        test('основной → обычный запрещён', () async {
            expect(
                () => saveTransfer(
                    amountMinor: 10000,
                    fromAccountId: 'm',
                    toAccountId: 'r1',
                ),
                throwsA(isA<DomainException>()),
            );
            expect(transactions.operations, isEmpty);
        });

        test('перевод «сам в себя» запрещён', () async {
            expect(
                () => saveTransfer(
                    amountMinor: 10000,
                    fromAccountId: 'r1',
                    toAccountId: 'r1',
                ),
                throwsA(isA<DomainException>()),
            );
        });

        test('перевод с датой в будущем отклоняется', () async {
            expect(
                () => saveTransfer(
                    amountMinor: 10000,
                    fromAccountId: 'b',
                    toAccountId: 'm',
                    date: DateTime.now().add(const Duration(days: 3)),
                ),
                throwsA(isA<DomainException>()),
            );
            expect(transactions.operations, isEmpty);
        });
    });

    group('SetDailyRate / SetNegativeThreshold', () {
        test('норма сохраняется с указанного дня', () async {
            final from = DateTime(2026, 12, 10);
            await setRate(rateMinor: 70000, effectiveFrom: from);

            expect(rates.records.single.rateMinor, 70000);
        });

        test('нулевая норма отклоняется', () async {
            expect(
                () => setRate(rateMinor: 0),
                throwsA(isA<DomainException>()),
            );
        });

        test('порог сохраняется; отрицательный отклоняется', () async {
            await setThreshold(thresholdMinor: 300000);
            expect(settings.negativeThresholdMinor, 300000);

            expect(
                () => setThreshold(thresholdMinor: -1),
                throwsA(isA<DomainException>()),
            );
        });
    });
}
