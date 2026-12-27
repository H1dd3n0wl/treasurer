import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/presentation/app.dart';
import 'package:treasurer/presentation/screens/settings/settings_screen.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты экрана «Настройки» (PRD 7.6).
void main() {
    testWidgets('настройки показывают норму, порог, счета и категории',
        (tester) async {
        final harness = buildTestHarness(rateMinor: 70000, thresholdMinor: 300000);

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        // Открываем вкладку «Настройки».
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Норма и порог'), findsOneWidget);
        expect(find.text('Дневная норма'), findsOneWidget);
        expect(find.text('+700,00'), findsWidgets);
        expect(find.text('Допустимый минус'), findsOneWidget);
        expect(find.text('-3\u00A0000,00'), findsOneWidget);
        expect(find.text('Уведомления'), findsOneWidget);

        // Счета из fake-репозитория.
        expect(find.text('Счета'), findsOneWidget);
        expect(find.text('Основной'), findsWidgets);
        expect(find.text('Буфер'), findsWidgets);
        expect(find.text('Карта'), findsOneWidget);

        // Категории ниже по списку — прокручиваем (ленивый ListView).
        await tester.scrollUntilVisible(
            find.text('Категории'),
            200,
            scrollable: find.descendant(
                of: find.byType(SettingsScreen),
                matching: find.byType(Scrollable),
            ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Категории'), findsOneWidget);
        expect(find.text('Продукты'), findsOneWidget);
    });

    testWidgets('порог сохраняется через диалог', (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Допустимый минус'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('threshold-field')), '3000');
        await tester.tap(find.text('Сохранить').last);
        await tester.pumpAndSettle();

        expect(harness.settings.negativeThresholdMinor, 300000);
        expect(find.text('-3\u00A0000,00'), findsOneWidget);
    });
}
