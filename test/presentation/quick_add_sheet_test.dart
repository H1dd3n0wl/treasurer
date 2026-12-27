import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/presentation/app.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты формы быстрого ввода (PRD 7.3).
void main() {
    testWidgets('расход сохраняется через форму', (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('quick-add-amount')),
            '150',
        );
        await tester.tap(find.text('Продукты'));
        await tester.pump();
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(harness.transactions.operations, hasLength(1));
        final operation = harness.transactions.operations.single;
        expect(operation.type, OperationType.expense);
        expect(operation.amountMinor, 15000);
        expect(operation.categoryId, 'c-food');
        // Панель закрылась.
        expect(find.text('Быстрый ввод'), findsNothing);
    });

    testWidgets('без категории расход не сохраняется', (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.enterText(
            find.byKey(const Key('quick-add-amount')),
            '100',
        );
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(harness.transactions.operations, isEmpty);
        expect(find.text('Выберите категорию'), findsOneWidget);
    });

    testWidgets('в списке «Из счёта» нет основного счёта (запрет переводов '
        'из основного)', (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Перевод').first);
        await tester.pumpAndSettle();

        // Инспектируем внутренний DropdownButton «Из счёта»: его items —
        // ровно список допустимых источников, без выбранного значения.
        final fromButton = tester
            .widgetList<DropdownButton<String>>(
                find.byType(DropdownButton<String>),
            )
            .first;
        final fromIds =
            fromButton.items!.map((item) => item.value).toList();

        expect(fromIds.contains('m'), isFalse,
            reason: 'Основной счёт не должен быть источником перевода');
        expect(fromIds, ['b', 'r1', 'r2']);
    });

    testWidgets('разрешённый перевод Наличные → Основной сохраняется',
        (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Перевод').first);
        await tester.pumpAndSettle();
        await tester.enterText(
            find.byKey(const Key('quick-add-amount')),
            '10',
        );
        // Дефолты: из = первый не-основной, на = первый счёт (Основной).
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(harness.transactions.operations, hasLength(1));
        final operation = harness.transactions.operations.single;
        expect(operation.type, OperationType.transfer);
        // Дефолт «из»: первый не-основной счёт (Буфер).
        expect(operation.accountId, 'b');
        // Дефолт «на»: первый счёт в списке (Основной).
        expect(operation.accountToId, 'm');
    });
}
