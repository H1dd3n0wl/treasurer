import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/usecases/delete_category.dart';
import 'package:treasurer/domain/usecases/save_category.dart';

import 'fake_repositories.dart';

/// Тесты правил категорий (PRD 6.3, решения владельца от 28.12):
/// уникальность имени, воскрешение удалённой, удаление с операциями —
/// мягкое, без операций — полное.
void main() {
    late FakeCategoriesRepository categories;
    late FakeTransactionsRepository transactions;
    late SaveCategory saveCategory;
    late DeleteCategory deleteCategory;

    Category expenseCat(String id, String name, {bool deleted = false}) =>
        Category(
            id: id,
            name: name,
            kind: CategoryKind.expense,
            icon: 'i',
            color: 0xFFEF5350,
            isBuiltIn: false,
            isHidden: false,
            sortOrder: 100,
            deletedAt: deleted ? 1 : null,
        );

    setUp(() {
        categories = FakeCategoriesRepository([
            expenseCat('alive', 'Кафе'),
            expenseCat('deleted', 'Игры', deleted: true),
        ]);
        transactions = FakeTransactionsRepository();
        saveCategory = SaveCategory(categoriesRepository: categories);
        deleteCategory = DeleteCategory(
            categoriesRepository: categories,
            transactionsRepository: transactions,
        );
    });

    test('живая категория с тем же именем — ошибка', () async {
        expect(
            () => saveCategory(
                name: 'кафе', // без учёта регистра
                kind: CategoryKind.expense,
                color: 0xFF42A5F5,
            ),
            throwsA(isA<DomainException>()),
        );
    });

    test('одно имя в разных типах разрешено', () async {
        await saveCategory(
            name: 'Кафе',
            kind: CategoryKind.income,
            color: 0xFF42A5F5,
        );
        expect((await categories.getAllIncludingDeleted()), hasLength(3));
    });

    test('воскрешение: удалённая категория возвращается с новым цветом',
        () async {
        await saveCategory(
            name: 'Игры',
            kind: CategoryKind.expense,
            color: 0xFF42A5F5,
        );

        // Новая строка НЕ создана — воскрешена старая с тем же id.
        final all = await categories.getAllIncludingDeleted();
        expect(all, hasLength(2)); // Кафе + воскресшая Игры
        final games = await categories.getById('deleted');
        expect(games!.deletedAt, isNull);
        expect(games.color, 0xFF42A5F5);
        expect((await categories.getAllLive()).length, 2);
    });

    test('правка живой категории обновляет имя и цвет', () async {
        await saveCategory(
            name: 'Кафе и десерты',
            kind: CategoryKind.expense,
            color: 0xFFFFA726,
            existingId: 'alive',
        );

        final updated = await categories.getById('alive');
        expect(updated!.name, 'Кафе и десерты');
        expect(updated.color, 0xFFFFA726);
    });

    test('пустое название отклоняется', () async {
        expect(
            () => saveCategory(
                name: '   ',
                kind: CategoryKind.expense,
                color: 0xFF42A5F5,
            ),
            throwsA(isA<DomainException>()),
        );
    });

    group('DeleteCategory', () {
        test('без операций — полное удаление (строки нет вообще)', () async {
            await deleteCategory('deleted'); // удалённая категория без операций

            expect(await categories.getById('deleted'), isNull);
            expect(await categories.getAllIncludingDeleted(), hasLength(1));
        });

        test('с живыми операциями — мягкое удаление (имя остаётся)',
            () async {
            transactions.operations.add(TxOperation(
                id: 'op-1',
                type: OperationType.expense,
                amountMinor: 10000,
                accountId: 'm',
                categoryId: 'alive',
                dateMs: 0,
            ));

            await deleteCategory('alive');

            // Фильтр (getAllLive) больше не показывает категорию…
            expect(await categories.getAllLive(), hasLength(1)); // только Кафе
            // …но имя сохранилось для старых операций.
            expect((await categories.getById('alive'))!.name, 'Кафе');
        });
    });
}
