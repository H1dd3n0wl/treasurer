import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/presentation/providers/analytics_provider.dart';

/// Пограничные сценарии круговой диаграммы — по вопросам владельца
/// от 28.12:
///
/// Сценарий 1: категория «Игры» (красный) → операция → удаление → новая
/// «Игры» (синий) → операции. Обе записи существуют в БД (удалённая —
/// мягко), поэтому в аналитике это ДВА отдельных сектора с одним именем
/// и разными цветами.
///
/// Сценарий 2: категории с РАЗНЫМИ именами и ОДНИМ цветом — на диаграмме
/// сектора сливаются в один цвет, различить их можно только по легенде
/// (имя + сумма + доля).
void main() {
    final now = DateTime(2026, 12, 10);

    Category category(String id, String name, int color) => Category(
        id: id,
        name: name,
        kind: CategoryKind.expense,
        icon: 'i',
        color: color,
        isBuiltIn: false,
        isHidden: false,
        sortOrder: 0,
    );

    TxOperation expense({
        required String id,
        required int amountMinor,
        required String categoryId,
        required DateTime date,
    }) =>
        TxOperation(
            id: id,
            type: OperationType.expense,
            amountMinor: amountMinor,
            accountId: 'm',
            categoryId: categoryId,
            dateMs: date.millisecondsSinceEpoch,
        );

    test('сценарий 1: пересоздание категории с тем же именем — два сектора',
        () async {
        // «Игры» (красная): операция 100, затем удаление.
        // «Игры» (синяя, новый id): операции 200 + 50.
        final categories = [
            category('games-old', 'Игры', 0xFFEF5350),
            category('games-new', 'Игры', 0xFF42A5F5),
        ];
        final operations = [
            expense(
                id: 'op-1',
                amountMinor: 10000,
                categoryId: 'games-old',
                date: DateTime(2026, 12, 1),
            ),
            expense(
                id: 'op-2',
                amountMinor: 20000,
                categoryId: 'games-new',
                date: DateTime(2026, 12, 5),
            ),
            expense(
                id: 'op-3',
                amountMinor: 5000,
                categoryId: 'games-new',
                date: DateTime(2026, 12, 8),
            ),
        ];

        final data = buildAnalytics(
            operations: operations,
            categories: categories, // включая удалённую
            accounts: analyticsAccounts,
            filters: const AnalyticsFilters(),
            now: now,
        );

        // Два разных сектора с одним именем и разными цветами.
        expect(data.categoryShares, hasLength(2));
        expect(data.categoryShares.every((s) => s.name == 'Игры'), isTrue);

        final oldShare = data.categoryShares.firstWhere(
            (s) => s.color == 0xFFEF5350,
        );
        final newShare = data.categoryShares.firstWhere(
            (s) => s.color == 0xFF42A5F5,
        );
        expect(oldShare.amountMinor, 10000);
        expect(newShare.amountMinor, 25000);
        // Сортировка по убыванию: новая категория первая.
        expect(data.categoryShares.first.color, 0xFF42A5F5);
        expect(data.totalExpenseMinor, 35000);
    });

    test('сценарий 2: разные имена, один цвет — сектора сливаются визуально',
        () async {
        // «Кафе» и «Столовая» — оба зелёные.
        final categories = [
            category('cafe', 'Кафе', 0xFF66BB6A),
            category('canteen', 'Столовая', 0xFF66BB6A),
        ];
        final operations = [
            expense(
                id: 'op-1',
                amountMinor: 30000,
                categoryId: 'cafe',
                date: DateTime(2026, 12, 3),
            ),
            expense(
                id: 'op-2',
                amountMinor: 10000,
                categoryId: 'canteen',
                date: DateTime(2026, 12, 6),
            ),
        ];

        final data = buildAnalytics(
            operations: operations,
            categories: categories,
            accounts: analyticsAccounts,
            filters: const AnalyticsFilters(),
            now: now,
        );

        expect(data.categoryShares, hasLength(2));
        // Цвета совпадают — на диаграмме сектора неразличимы, но в легенде
        // видно оба имени с суммами и долями.
        expect(data.categoryShares[0].name, 'Кафе');
        expect(data.categoryShares[0].color, 0xFF66BB6A);
        expect(data.categoryShares[0].share, closeTo(0.75, 0.01));
        expect(data.categoryShares[1].name, 'Столовая');
        expect(data.categoryShares[1].share, closeTo(0.25, 0.01));
    });

    test('сценарий 1, вариант: удалённая категория без пересоздания — '
        'имя и цвет сохраняются, не «Прочее»', () async {
        // Проверка починенного бага: удалённая категория в аналитике
        // НЕ превращается в «Прочее».
        final categories = [
            category('games-old', 'Игры', 0xFFEF5350), // «удалена»
        ];
        final operations = [
            expense(
                id: 'op-1',
                amountMinor: 10000,
                categoryId: 'games-old',
                date: DateTime(2026, 12, 1),
            ),
        ];

        final data = buildAnalytics(
            operations: operations,
            categories: categories,
            accounts: analyticsAccounts,
            filters: const AnalyticsFilters(),
            now: now,
        );

        expect(data.categoryShares, hasLength(1));
        expect(data.categoryShares.single.name, 'Игры');
        expect(data.categoryShares.single.color, 0xFFEF5350);
    });
}

/// Счета для расчёта (в аналитике используются живые счета).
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
];
