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

    testWidgets('запрещённый перевод main→regular отклоняется', (tester) async {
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
        // Дефолты: из = первый счёт (Основной), на = последний (Наличные).
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(harness.transactions.operations, isEmpty);
        expect(find.textContaining('запрещён'), findsOneWidget);
    });
}
