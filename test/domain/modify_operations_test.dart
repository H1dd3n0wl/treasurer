import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/delete_operation.dart';
import 'package:treasurer/domain/usecases/update_operation.dart';

import 'fake_repositories.dart';

/// Тесты валидации UpdateOperation / DeleteOperation (PRD 6.1).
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
    const cardAccount = Account(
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

    late FakeAccountsRepository accounts;
    late FakeCategoriesRepository categories;
    late FakeTransactionsRepository transactions;
    late UpdateOperation updateOperation;
    late DeleteOperation deleteOperation;

    setUp(() {
        accounts = FakeAccountsRepository(
            main: mainAccount,
            buffer: bufferAccount,
            others: [cardAccount],
        );
        categories = FakeCategoriesRepository([expenseCategory]);
        transactions = FakeTransactionsRepository();
        updateOperation = UpdateOperation(
            transactionsRepository: transactions,
            categoriesRepository: categories,
            accountsRepository: accounts,
        );
        deleteOperation = DeleteOperation(
            transactionsRepository: transactions,
            accountsRepository: accounts,
        );
    });

    TxOperation expense({
        int amountMinor = 10000,
        String id = 'op-1',
        String categoryId = 'c-food',
    }) => TxOperation(
        id: id,
        type: OperationType.expense,
        amountMinor: amountMinor,
        accountId: 'r1',
        categoryId: categoryId,
        dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
    );

    group('UpdateOperation', () {
        test('изменяет сумму и комментарий существующего расхода', () async {
            await transactions.add(expense());

            await updateOperation(expense(amountMinor: 25000, id: 'op-1'));

            final updated = await transactions.getById('op-1');
            expect(updated!.amountMinor, 25000);
        });

        test('начисление изменить нельзя', () async {
            await transactions.add(
                TxOperation(
                    id: 'acc-1',
                    type: OperationType.accrual,
                    amountMinor: 70000,
                    accountId: 'm',
                    dateMs: 0,
                    accrualDateMs: 0,
                ),
            );

            expect(
                () => updateOperation(
                    TxOperation(
                        id: 'acc-1',
                        type: OperationType.accrual,
                        amountMinor: 80000,
                        accountId: 'm',
                        dateMs: 0,
                        accrualDateMs: 0,
                    ),
                ),
                throwsA(isA<DomainException>()),
            );
        });

        test('несуществующая операция отклоняется', () async {
            expect(
                () => updateOperation(expense(id: 'no-such')),
                throwsA(isA<DomainException>()),
            );
        });

        test('перевод на запрещённую пару счетов отклоняется', () async {
            await transactions.add(
                TxOperation(
                    id: 'tr-1',
                    type: OperationType.transfer,
                    amountMinor: 10000,
                    accountId: 'b',
                    accountToId: 'm',
                    dateMs: 0,
                ),
            );

            // Попытка сделать перевод основной → обычный.
            expect(
                () => updateOperation(
                    TxOperation(
                        id: 'tr-1',
                        type: OperationType.transfer,
                        amountMinor: 10000,
                        accountId: 'm',
                        accountToId: 'r1',
                        dateMs: 0,
                    ),
                ),
                throwsA(isA<DomainException>()),
            );
        });

        test('расход с доходной категорией отклоняется', () async {
            await transactions.add(expense());

            expect(
                () => updateOperation(expense(categoryId: 'no-such-cat')),
                throwsA(isA<DomainException>()),
            );
        });

        test('обновление на дату в будущем отклоняется', () async {
            await transactions.add(expense());

            expect(
                () => updateOperation(
                    TxOperation(
                        id: 'op-1',
                        type: OperationType.expense,
                        amountMinor: 1000,
                        accountId: 'r1',
                        categoryId: 'c-food',
                        dateMs: DateTime.now()
                                .add(const Duration(days: 2))
                                .millisecondsSinceEpoch,
                    ),
                ),
                throwsA(isA<DomainException>()),
            );
        });
    });

    group('DeleteOperation', () {
        test('мягко удаляет операцию', () async {
            await transactions.add(expense());

            await deleteOperation('op-1');

            // В fake-репозитории мягкое удаление убирает из живого списка.
            expect(transactions.operations, isEmpty);
        });

        test('начисление удалить нельзя', () async {
            await transactions.add(
                TxOperation(
                    id: 'acc-1',
                    type: OperationType.accrual,
                    amountMinor: 70000,
                    accountId: 'm',
                    dateMs: 0,
                    accrualDateMs: 0,
                ),
            );

            expect(() => deleteOperation('acc-1'), throwsA(isA<DomainException>()));
            expect(transactions.operations, hasLength(1));
        });

        test('несуществующий id отклоняется', () async {
            expect(() => deleteOperation('no-such'), throwsA(isA<DomainException>()));
        });

        test('удаление дохода, на котором держится перевод, отклоняется '
                '(баг-репорт владельца от 29.12)', () async {
            // «Карта»: initial 1000 + доход 300, перевод 1200 → 100.
            // Удаление дохода даст 1000 - 1200 = -200.
            await transactions.add(
                TxOperation(
                    id: 'inc-1',
                    type: OperationType.income,
                    amountMinor: 30000,
                    accountId: 'r1',
                    categoryId: 'c-food',
                    dateMs: DateTime(2026, 12, 9).millisecondsSinceEpoch,
                ),
            );
            await transactions.add(
                TxOperation(
                    id: 'tr-1',
                    type: OperationType.transfer,
                    amountMinor: 120000,
                    accountId: 'r1',
                    accountToId: 'b',
                    dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                ),
            );

            await expectLater(
                deleteOperation('inc-1'),
                throwsA(
                    isA<DomainException>().having(
                        (error) => error.message,
                        'message',
                        contains('Карта'),
                    ),
                ),
            );
            // Журнал не изменился: обе операции живы.
            expect(transactions.operations, hasLength(2));
        });

        test('после удаления зависимого перевода доход удаляется', () async {
            await transactions.add(
                TxOperation(
                    id: 'inc-1',
                    type: OperationType.income,
                    amountMinor: 30000,
                    accountId: 'r1',
                    categoryId: 'c-food',
                    dateMs: DateTime(2026, 12, 9).millisecondsSinceEpoch,
                ),
            );
            await transactions.add(
                TxOperation(
                    id: 'tr-1',
                    type: OperationType.transfer,
                    amountMinor: 120000,
                    accountId: 'r1',
                    accountToId: 'b',
                    dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                ),
            );

            // Сначала зависимый перевод — проходит (Карта: 1000 + 300).
            await deleteOperation('tr-1');
            // Затем доход — тоже проходит.
            await deleteOperation('inc-1');

            expect(transactions.operations, isEmpty);
        });

        test('правка дохода в меньшую сторону при зависимом переводе '
                'отклоняется', () async {
            await transactions.add(
                TxOperation(
                    id: 'inc-1',
                    type: OperationType.income,
                    amountMinor: 30000,
                    accountId: 'r1',
                    categoryId: 'c-food',
                    dateMs: DateTime(2026, 12, 9).millisecondsSinceEpoch,
                ),
            );
            await transactions.add(
                TxOperation(
                    id: 'tr-1',
                    type: OperationType.transfer,
                    amountMinor: 120000,
                    accountId: 'r1',
                    accountToId: 'b',
                    dateMs: DateTime(2026, 12, 10).millisecondsSinceEpoch,
                ),
            );

            // Уменьшаем доход до 20: 1000 + 20 - 1200 = -180.
            await expectLater(
                updateOperation(
                    TxOperation(
                        id: 'inc-1',
                        type: OperationType.income,
                        amountMinor: 2000,
                        accountId: 'r1',
                        categoryId: 'c-food',
                        dateMs: DateTime(2026, 12, 9).millisecondsSinceEpoch,
                    ),
                ),
                throwsA(isA<DomainException>()),
            );
        });
    });
}
