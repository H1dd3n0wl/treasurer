import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/presentation/app.dart';

import '../helpers/test_harness.dart';

/// Виджет-тесты дашборда: данные из fake-репозиториев (PRD 7.1).
void main() {
    testWidgets('дашборд показывает локальный баланс, норму и операции',
        (tester) async {
        final harness = buildTestHarness(
            operations: [todayExpense(amountMinor: 25000)],
            rateMinor: 70000,
            snapshotLocalMinor: 45000,
        );

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        // Локальный баланс 450,00; расход сегодня/за месяц 250,00
        // (карточки и строка в списке последних операций).
        expect(find.text('Локальный баланс'), findsOneWidget);
        expect(find.text('450,00'), findsWidgets);
        expect(find.text('-250,00'), findsWidgets);
        // Норма из fake-репозитория отображается (в UI подпись с двоеточием).
        expect(find.textContaining('Норма в день'), findsOneWidget);
        // Карточка буфера присутствует.
        expect(find.text('Баланс буфера'), findsOneWidget);
    });

    testWidgets('без нормы показывается подсказка установить норму',
        (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        expect(find.text('Норма не задана — начисления не идут'), findsOneWidget);
        expect(find.byKey(const Key('dashboard-set-rate')), findsOneWidget);
    });

    testWidgets('кнопка нормы открывает диалог и сохраняет значение',
        (tester) async {
        final harness = buildTestHarness();

        await tester.pumpWidget(harness.wrap(const TreasurerApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dashboard-set-rate')));
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('set-rate-field')), '500');
        await tester.tap(find.text('Сохранить').last);
        await tester.pumpAndSettle();

        // Снекбар подтверждает сохранение нормы.
        expect(find.text('Сохранено'), findsOneWidget);
        // Дашборд перезагрузился: регенерация покрыла период с 1-го числа
        // месяца (дата начала) по сегодня ОДНОЙ группой по новой норме 500
        // (решение владельца от 28.12: ретроактивное начисление).
        final daysElapsed = DateTime.now().day;
        expect(harness.transactions.operations, hasLength(1));
        final accrual = harness.transactions.operations.single;
        expect(accrual.type, OperationType.accrual);
        expect(accrual.amountMinor, 50000 * daysElapsed);
    });
}
