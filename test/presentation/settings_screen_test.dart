import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/presentation/app.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/presentation/screens/settings/application_settings_screen.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты настроек: меню и три подэкрана (PRD 7.6).
void main() {
    Future<void> openTab(WidgetTester tester) async {
        final harness = buildTestHarness(
            rateMinor: 70000,
            thresholdMinor: 300000,
        );
        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
    }

    testWidgets('меню настроек показывает три подэкрана', (tester) async {
        await openTab(tester);

        expect(find.text('Настройки приложения'), findsOneWidget);
        expect(find.text('Счета'), findsOneWidget);
        expect(find.text('Категории'), findsOneWidget);
    });

    testWidgets('переключение темы сохраняет выбор (тёмная → светлая)',
        (tester) async {
        final harness = buildTestHarness();
        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Настройки приложения'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
            find.text('Тема'),
            200,
            scrollable: find.descendant(
                of: find.byType(ApplicationSettingsScreen),
                matching: find.byType(Scrollable),
            ),
        );
        await tester.pumpAndSettle();

        // По умолчанию выбрана тёмная.
        expect(find.text('Тёмная'), findsOneWidget);
        expect(find.text('Светлая'), findsOneWidget);

        // Переключаем на светлую.
        await tester.tap(find.text('Светлая'));
        await tester.pumpAndSettle();

        expect(harness.settings.themeMode, AppThemeMode.light);
    });

    testWidgets('счёт с операциями: кнопки «Удалить» нет, пустой — есть',
        (tester) async {
        final harness = buildTestHarness(
            operations: [
                todayExpense(amountMinor: 500, id: 'e-card', accountId: 'r1'),
            ],
        );

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Счета'));
        await tester.pumpAndSettle();

        // «Карта» (r1) — есть операция: кнопки «Удалить» в диалоге нет.
        await tester.tap(find.text('Карта'));
        await tester.pumpAndSettle();
        expect(find.text('Удалить'), findsNothing);
        await tester.tap(find.text('Отмена'));
        await tester.pumpAndSettle();

        // «Наличные» (r2) — операций нет: кнопка «Удалить» доступна.
        await tester.tap(find.text('Наличные'));
        await tester.pumpAndSettle();
        expect(find.text('Удалить'), findsOneWidget);
    });

    testWidgets('подэкран приложения: норма, порог; порог сохраняется',
        (tester) async {
        final harness = buildTestHarness(rateMinor: 70000, thresholdMinor: 0);
        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Настройки приложения'));
        await tester.pumpAndSettle();

        expect(find.text('Норма и порог'), findsOneWidget);
        expect(find.text('Дневная норма'), findsOneWidget);
        expect(find.text('+700,00'), findsWidgets);
        expect(find.text('Минус недопустим'), findsOneWidget);
        expect(find.text('Уведомления'), findsOneWidget);

        await tester.tap(find.text('Допустимый минус'));
        await tester.pumpAndSettle();
        await tester.enterText(
            find.byKey(const Key('threshold-field')),
            '3000',
        );
        await tester.tap(find.text('Сохранить').last);
        await tester.pumpAndSettle();

        expect(harness.settings.negativeThresholdMinor, 300000);
        expect(find.text('-3\u00A0000,00'), findsOneWidget);
    });

    testWidgets('подэкран счетов показывает счёт с цветной точкой',
        (tester) async {
        await openTab(tester);

        await tester.tap(find.text('Счета'));
        await tester.pumpAndSettle();

        expect(find.text('Карта'), findsOneWidget);
        expect(find.text('Добавить счёт'), findsOneWidget);
        expect(find.textContaining('удалить'), findsWidgets);
    });

    testWidgets('подэкран категорий показывает категории', (tester) async {
        await openTab(tester);

        await tester.tap(find.text('Категории'));
        await tester.pumpAndSettle();

        expect(find.text('Продукты'), findsOneWidget);
        expect(find.text('Зарплата'), findsOneWidget);
        // Две кнопки добавления — по одной под каждой секцией.
        expect(find.text('Добавить расходную категорию'), findsOneWidget);
        expect(find.text('Добавить доходную категорию'), findsOneWidget);
        expect(find.text('Добавить категорию'), findsNothing);
    });

    testWidgets('полный сброс: подтверждение вызывает ResetAllData',
        (tester) async {
        final harness = buildTestHarness(rateMinor: 70000, thresholdMinor: 0);
        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Настройки приложения'));
        await tester.pumpAndSettle();

        expect(find.text('Полный сброс'), findsOneWidget);

        // Диалог подтверждения; отмена — сброс НЕ вызывается.
        // Кнопка «Полный сброс» ниже видимой области — прокручиваем к ней.
        await tester.scrollUntilVisible(
            find.text('Полный сброс'),
            200,
            scrollable: find
                .descendant(
                    of: find.byType(ApplicationSettingsScreen),
                    matching: find.byType(Scrollable),
                )
                .first,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Полный сброс'));
        await tester.pumpAndSettle();
        expect(find.text('Полный сброс данных?'), findsOneWidget);
        await tester.tap(find.text('Отмена'));
        await tester.pumpAndSettle();
        expect(harness.backup.resetCount, 0);

        // Подтверждение — сброс выполнен, показан тост.
        await tester.tap(find.text('Полный сброс'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сбросить'));
        await tester.pumpAndSettle();
        expect(harness.backup.resetCount, 1);
        expect(find.text('Данные сброшены'), findsOneWidget);
    });
}
