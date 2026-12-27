import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/presentation/app.dart';
import 'package:treasurer/presentation/screens/analytics/analytics_screen.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты экрана «Аналитика» (PRD 7.5).
void main() {
    testWidgets('аналитика показывает категории, сравнение и топ', (tester) async {
        final harness = buildTestHarness(
            operations: [
                todayExpense(amountMinor: 25000, id: 'e-food', accountId: 'm'),
            ],
        );

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        // Открываем вкладку «Аналитика».
        await tester.tap(find.byIcon(Icons.pie_chart_outline));
        await tester.pumpAndSettle();

        expect(find.text('По категориям'), findsOneWidget);
        // Легенда: категория расхода видна.
        expect(find.text('Продукты'), findsWidgets);
        expect(find.text('Динамика по месяцам'), findsOneWidget);

        // Нижние карточки ListView строит лениво — прокручиваем к ним.
        await tester.scrollUntilVisible(
            find.text('Сравнение периодов'),
            200,
            scrollable: find.descendant(
                of: find.byType(AnalyticsScreen),
                matching: find.byType(Scrollable),
            ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Сравнение периодов'), findsOneWidget);
        // В прошлом месяце данных нет → сравнение недоступно.
        expect(find.text('В прошлом месяце нет данных'), findsOneWidget);

        await tester.scrollUntilVisible(
            find.text('Топ операций'),
            200,
            scrollable: find.descendant(
                of: find.byType(AnalyticsScreen),
                matching: find.byType(Scrollable),
            ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Топ операций'), findsOneWidget);
    });

    testWidgets('без операций аналитика показывает пустое состояние',
        (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.pie_chart_outline));
        await tester.pumpAndSettle();

        expect(find.text('Нет расходов за период'), findsWidgets);
    });
}
