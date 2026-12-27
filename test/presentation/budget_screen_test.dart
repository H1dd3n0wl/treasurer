import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/presentation/app.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты экрана «Бюджет» (PRD 7.4).
void main() {
    testWidgets('бюджет показывает порог, норму и график', (tester) async {
        final harness = buildTestHarness(
            rateMinor: 70000,
            snapshotLocalMinor: 20000,
            thresholdMinor: 300000,
        );

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        // Открываем вкладку «Бюджет» (по иконке: текст дублируется заголовком).
        await tester.tap(find.byIcon(Icons.savings_outlined));
        await tester.pumpAndSettle();

        // Локальный баланс и порог: −3000 → остаток до порога.
        // (Текст баланса есть и на дашборде — IndexedStack строит все вкладки.)
        expect(find.text('Локальный баланс'), findsWidgets);
        expect(find.text('200,00'), findsWidgets);
        expect(find.text('Допустимый минус'), findsOneWidget);
        expect(find.text('-3\u00A0000,00'), findsOneWidget);
        expect(find.text('Остаток до порога'), findsOneWidget);
        expect(find.text('3\u00A0200,00'), findsOneWidget);
        // Текущая норма и история (норма менялась: +700 в карточке и в графике
        // оси; история появляется только при нескольких записях — здесь одна,
        // значит секции «История нормы» быть не должно).
        expect(find.textContaining('Текущая норма'), findsOneWidget);
        expect(find.text('История нормы'), findsNothing);
        // График.
        expect(find.text('Баланс за 30 дней'), findsOneWidget);
    });

    testWidgets('при нуле порога показывается «минус недопустим»',
        (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.savings_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Минус недопустим'), findsOneWidget);
    });
}
