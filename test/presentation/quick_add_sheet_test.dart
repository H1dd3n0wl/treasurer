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

    testWidgets('в списке «Из счёта» основной счёт заблокирован',
        (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Перевод').first);
        await tester.pumpAndSettle();

        // Инспектируем внутренний DropdownButton «Из счёта»: список содержит
        // ВСЕ счета (краш-ассерта «0 или 2+ item» больше нет), но пункт
        // «Основной» заблокирован — переводы из основного запрещены.
        final fromButton = tester
            .widgetList<DropdownButton<String>>(
                find.byType(DropdownButton<String>),
            )
            .first;
        expect(fromButton.items, hasLength(4)); // m + b + r1 + r2
        final mainItem =
            fromButton.items!.firstWhere((item) => item.value == 'm');
        expect(mainItem.enabled, isFalse,
            reason: 'Основной счёт не может быть источником перевода');
        // Остальные доступны.
        expect(
            fromButton.items!.where((item) => item.value != 'm'),
            everyElement(
                isA<DropdownMenuItem<String>>().having(
                    (item) => item.enabled,
                    'enabled',
                    isTrue,
                ),
            ),
        );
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
