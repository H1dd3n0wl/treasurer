import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:treasurer/presentation/app.dart';

void main() {
    testWidgets('Каркас: навигация и кнопка быстрого ввода', (tester) async {
        await tester.pumpWidget(const ProviderScope(child: TreasurerApp()));
        await tester.pumpAndSettle();

        // Нижняя панель навигации и кнопка «+» присутствуют на каркасе.
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);

        // Тап по «+» открывает панель быстрого ввода.
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(find.text('Быстрый ввод'), findsOneWidget);
    });
}
