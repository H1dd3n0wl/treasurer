import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/presentation/providers/analytics_provider.dart';

/// Тесты чистой функции аналитики (PRD 7.5).
void main() {
    final now = DateTime(2026, 12, 10);

    const analyticsAccounts = [
        Account(
            id: 'm',
            name: 'Основной',
            kind: AccountKind.main,
            icon: 'i',
            color: 0xFF000000,
            isArchived: false,
            sortOrder: 0,
            createdAtMs: 0,
        ),
        Account(
            id: 'b',
            name: 'Буфер',
            kind: AccountKind.buffer,
            icon: 'i',
            color: 0xFF000000,
            isArchived: false,
            sortOrder: 1,
            createdAtMs: 0,
        ),
    ];

    const foodCategory = Category(
        id: 'c-food',
        name: 'Продукты',
        kind: CategoryKind.expense,
        icon: 'i',
        color: 0xFF66BB6A,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 0,
    );
    const cafeCategory = Category(
        id: 'c-cafe',
        name: 'Кафе',
        kind: CategoryKind.expense,
        icon: 'i',
        color: 0xFFFFA726,
        isBuiltIn: true,
        isHidden: false,
        sortOrder: 1,
    );

    TxOperation expense({
        required int amountMinor,
        required DateTime date,
        String categoryId = 'c-food',
        String? note,
    }) =>
        TxOperation(
            id: 'op-${date.millisecondsSinceEpoch}-$amountMinor-$categoryId',
            type: OperationType.expense,
            amountMinor: amountMinor,
            accountId: 'm',
            categoryId: categoryId,
            dateMs: date.millisecondsSinceEpoch,
            note: note,
        );

    test('доли категорий, топ операций и сравнение периодов', () {
        final thisMonth = DateTime(2026, 12, 5);
        final prevMonth = DateTime(2026, 11, 8);
        final operations = [
            // Текущий месяц: 300 продукты + 200 кафе = 500.
            expense(amountMinor: 30000, date: thisMonth),
            expense(amountMinor: 20000, date: thisMonth, categoryId: 'c-cafe'),
            // Прошлый месяц: 100.
            expense(amountMinor: 10000, date: prevMonth),
            // Доход — не учитывается.
            TxOperation(
                id: 'inc',
                type: OperationType.income,
                amountMinor: 999999,
                accountId: 'm',
                categoryId: 'c-salary',
                dateMs: thisMonth.millisecondsSinceEpoch,
            ),
        ];

        final data = buildAnalytics(
            operations: operations,
            categories: [foodCategory, cafeCategory],
            accounts: analyticsAccounts,
            filters: const AnalyticsFilters(),
            now: now,
        );

        expect(data.totalExpenseMinor, 50000);
        expect(data.categoryShares, hasLength(2));
        // Сортировка по убыванию суммы.
        expect(data.categoryShares.first.name, 'Продукты');
        expect(data.categoryShares.first.amountMinor, 30000);
        expect(data.categoryShares.first.share, closeTo(0.6, 0.01));
        expect(data.categoryShares.last.name, 'Кафе');

        // Сравнение периодов: 500 против 100.
        expect(data.thisMonthExpenseMinor, 50000);
        expect(data.prevMonthExpenseMinor, 10000);
        expect(data.changePercent, closeTo(400, 0.5));

        // Динамика: 6 месяцев, последние два — 100 и 500.
        expect(data.monthlyExpensesMinor, hasLength(6));
        expect(data.monthlyExpensesMinor[4], 10000);
        expect(data.monthlyExpensesMinor[5], 50000);
        expect(data.monthLabels.last, 'дек');

        // График баланса: 30 точек; последняя — локальный баланс по формуле
        // (доход 999999 в основной − расходы 60000).
        expect(data.balanceByDayMinor, hasLength(30));
        expect(data.balanceByDayMinor.last, 939999);

        // Топ операций по убыванию.
        expect(data.topOperations.first.amountMinor, 30000);
    });

    test('произвольный период фильтрует расходы', () {
        final operations = [
            expense(amountMinor: 30000, date: DateTime(2026, 3, 10)),
            expense(amountMinor: 10000, date: DateTime(2026, 3, 20)),
            expense(amountMinor: 50000, date: DateTime(2026, 12, 1)),
        ];

        final data = buildAnalytics(
            operations: operations,
            categories: [foodCategory, cafeCategory],
            accounts: analyticsAccounts,
            filters: AnalyticsFilters(
                period: DateTimeRange(
                    start: DateTime(2026, 3, 1),
                    end: DateTime(2026, 3, 31),
                ),
            ),
            now: now,
        );

        expect(data.totalExpenseMinor, 40000);
        expect(data.categoryShares, hasLength(1));
        // Сравнение с прошлым месяцем относительно «сегодня», не периода.
        expect(data.thisMonthExpenseMinor, 50000);
    });

    test('нет прошлого месяца — сравнение невозможно', () {
        final data = buildAnalytics(
            operations: [expense(amountMinor: 30000, date: DateTime(2026, 12, 5))],
            categories: [foodCategory],
            accounts: analyticsAccounts,
            filters: const AnalyticsFilters(),
            now: now,
        );
        expect(data.changePercent, isNull);
    });
}
