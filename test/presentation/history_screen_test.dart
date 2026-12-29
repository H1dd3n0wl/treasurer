import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/presentation/app.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты истории операций (PRD 7.2).
void main() {
    testWidgets('история группирует по дням с итогом расходов', (tester) async {
        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        final harness = buildTestHarness(operations: [
            todayExpense(amountMinor: 20000, id: 'e-today'),
            // Доход сегодня.
            todayExpense(amountMinor: 100000, id: 'i-today'),
            // Расход вчера.
            todayExpense(amountMinor: 30000, id: 'e-yesterday'),
        ]);
        // Заменяем вторую операцию на доход (todayExpense создаёт расход).
        harness.transactions.operations[1] = harness.transactions.operations[1]
            .copyWithType(OperationType.income);
        harness.transactions.operations[2] =
            harness.transactions.operations[2].copyWithDate(yesterday);

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        // Открываем вкладку «История» (по иконке: текст дублируется заголовком).
        await tester.tap(find.byIcon(Icons.receipt_long_outlined));
        await tester.pumpAndSettle();

        // Два дня: итог по расходам каждого дня (плюс такие же суммы
        // в строках самих операций — отсюда findsWidgets).
        expect(find.text('-200,00'), findsWidgets);
        expect(find.text('-300,00'), findsWidgets);
        // Доход виден в списке.
        expect(find.text('Доход'), findsWidgets);
    });

    testWidgets('фильтр по типу скрывает другие операции', (tester) async {
        final harness = buildTestHarness(operations: [
            todayExpense(amountMinor: 20000, id: 'e-today'),
        ]);

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        // Открываем вкладку «История» (по иконке: текст дублируется заголовком).
        await tester.tap(find.byIcon(Icons.receipt_long_outlined));
        await tester.pumpAndSettle();

        // Раскрываем фильтры и выбираем тип «Доход».
        await tester.tap(find.text('Фильтры'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Доход').first);
        await tester.pumpAndSettle();

        // Расходные операции скрыты, список пуст.
        expect(find.text('-200,00'), findsNothing);
        expect(find.text('Ничего не найдено'), findsOneWidget);
    });

    testWidgets('выбор типа ограничивает категории, у перевода поля нет',
        (tester) async {
        final noon = DateTime.now().millisecondsSinceEpoch;
        final harness = buildTestHarness(operations: [
            // Перевод буфер↔регулярный: с типом «Перевод» он виден.
            TxOperation(
                id: 't1',
                type: OperationType.transfer,
                amountMinor: 5000,
                accountId: 'r1',
                accountToId: 'b',
                amountToMinor: 5000,
                dateMs: noon,
            ),
        ]);

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.receipt_long_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Фильтры'));
        await tester.pumpAndSettle();

        // Без типа: секции обеих видов категорий (замечание от 29.12).
        await tester.tap(find.text('Все категории'));
        await tester.pumpAndSettle();
        expect(find.text('Продукты'), findsOneWidget);
        expect(find.text('Зарплата'), findsOneWidget);
        await tester.tapAt(const Offset(10, 100));
        await tester.pumpAndSettle();

        // «Расход»: в списке только расходные категории.
        await tester.tap(find.text('Расход').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Все категории'));
        await tester.pumpAndSettle();
        expect(find.text('Продукты'), findsOneWidget);
        expect(find.text('Зарплата'), findsNothing);
        // Выбираем «Продукты» — выбранная категория в поле.
        await tester.tap(find.text('Продукты'));
        await tester.pumpAndSettle();
        expect(find.text('Продукты'), findsOneWidget);

        // «Перевод»: поле категорий скрыто, выбранная категория
        // сброшена — иначе висящий фильтр отсекает все переводы
        // (баг-репорт владельца от 29.12).
        await tester.tap(find.text('Перевод').first);
        await tester.pumpAndSettle();
        expect(find.text('Все категории'), findsNothing);

        // Возврат к «Все»: поле снова на месте и БЕЗ выбранной ранее
        // категории.
        await tester.tap(find.text('Все').first);
        await tester.pumpAndSettle();
        expect(find.text('Все категории'), findsOneWidget);
        expect(find.text('Продукты'), findsNothing);
    });

    testWidgets('фильтр «Перевод» показывает переводы', (tester) async {
        final harness = buildTestHarness(operations: [
            todayExpense(amountMinor: 20000, id: 'e1'),
            TxOperation(
                id: 't1',
                type: OperationType.transfer,
                amountMinor: 5000,
                accountId: 'r1',
                accountToId: 'b',
                amountToMinor: 5000,
                dateMs: DateTime.now().millisecondsSinceEpoch,
            ),
        ]);

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.receipt_long_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Фильтры'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Перевод').first);
        await tester.pumpAndSettle();

        // Перевод виден (метка суммы перевода — с «~»), расход скрыт.
        expect(find.text('~50,00'), findsOneWidget);
        expect(find.text('-200,00'), findsNothing);
    });
}

/// Расширения для правки полей операций в тестах.
extension on TxOperation {
    TxOperation copyWithType(OperationType type) => TxOperation(
        id: id,
        type: type,
        amountMinor: amountMinor,
        accountId: accountId,
        accountToId: accountToId,
        amountToMinor: amountToMinor,
        categoryId: type == OperationType.income ? 'c-salary' : categoryId,
        dateMs: dateMs,
        accrualDateMs: accrualDateMs,
        note: note,
    );

    TxOperation copyWithDate(DateTime date) => TxOperation(
        id: id,
        type: type,
        amountMinor: amountMinor,
        accountId: accountId,
        accountToId: accountToId,
        amountToMinor: amountToMinor,
        categoryId: categoryId,
        dateMs: localMidnight(date).millisecondsSinceEpoch + 43200000,
        accrualDateMs: accrualDateMs,
        note: note,
    );
}
