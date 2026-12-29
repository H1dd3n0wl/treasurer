import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:treasurer/data/database/app_database.dart';

/// Стартовые данные при первом запуске приложения (SPEC 7).
///
/// Счета: «Основной» (main), «Буфер» (buffer), «Наличные» (regular).
/// Категории: 15 расходных и 4 доходные, все встроенные (isBuiltIn).
/// Дата создания записей = момент первого запуска — точка старта начислений.

/// Описание одной встроенной категории для сидирования.
class SeedCategory {
    const SeedCategory(this.name, this.kind, this.icon, this.color);

    final String name;
    final String kind; // 'expense' | 'income'
    final String icon; // имя иконки Material
    final int color; // ARGB
}

/// Встроенные категории расходов (SPEC 7).
const List<SeedCategory> defaultExpenseCategories = [
    SeedCategory('Продукты', 'expense', 'shopping_cart', 0xFF66BB6A),
    SeedCategory('Кафе и рестораны', 'expense', 'restaurant', 0xFFFFA726),
    SeedCategory('Транспорт', 'expense', 'directions_bus', 0xFF42A5F5),
    SeedCategory('Жильё и коммуналка', 'expense', 'home', 0xFF5C6BC0),
    SeedCategory('Здоровье', 'expense', 'medical_services', 0xFFEF5350),
    SeedCategory('Одежда', 'expense', 'checkroom', 0xFFAB47BC),
    SeedCategory('Развлечения', 'expense', 'sports_esports', 0xFFEC407A),
    SeedCategory('Связь и интернет', 'expense', 'wifi', 0xFF26C6DA),
    SeedCategory('Подписки', 'expense', 'subscriptions', 0xFF26A69A),
    SeedCategory('Подарки', 'expense', 'card_giftcard', 0xFFFFCA28),
    SeedCategory('Образование', 'expense', 'school', 0xFF7E57C2),
    SeedCategory('Спорт', 'expense', 'fitness_center', 0xFF9CCC65),
    SeedCategory('Путешествия', 'expense', 'flight', 0xFF4FC3F7),
    SeedCategory('Хозтовары', 'expense', 'cleaning_services', 0xFF8D6E63),
    SeedCategory('Прочее', 'expense', 'category', 0xFF90A4AE),
];

/// Встроенные категории доходов (SPEC 7).
const List<SeedCategory> defaultIncomeCategories = [
    SeedCategory('Зарплата', 'income', 'payments', 0xFF66BB6A),
    SeedCategory('Подработка', 'income', 'work', 0xFF42A5F5),
    SeedCategory('Подарки', 'income', 'redeem', 0xFFEC407A),
    SeedCategory('Прочее', 'income', 'savings', 0xFF90A4AE),
];

/// Строки стартовых счетов с новыми UUID — общий источник для первого
/// запуска (seedIfEmpty) и полного сброса (DriftBackupRepository.resetToSeed).
List<AccountsCompanion> seedAccountRows({required int nowMs}) {
    const uuid = Uuid();
    return [
        AccountsCompanion.insert(
            id: uuid.v4(),
            name: 'Основной',
            kind: 'main',
            icon: 'account_balance_wallet',
            color: 0xFF3FA98E,
            createdAt: nowMs,
            updatedAt: nowMs,
        ),
        AccountsCompanion.insert(
            id: uuid.v4(),
            name: 'Буфер',
            kind: 'buffer',
            icon: 'savings',
            color: 0xFF7E57C2,
            createdAt: nowMs,
            updatedAt: nowMs,
        ),
        AccountsCompanion.insert(
            id: uuid.v4(),
            name: 'Наличные',
            kind: 'regular',
            icon: 'payments',
            color: 0xFF90A4AE,
            createdAt: nowMs,
            updatedAt: nowMs,
        ),
    ];
}

/// Строки встроенных категорий с новыми UUID (SPEC 7):
/// 15 расходных + 4 доходные.
List<CategoriesCompanion> seedCategoryRows({required int nowMs}) {
    const uuid = Uuid();
    return [
        for (final (index, c) in defaultExpenseCategories.indexed)
            CategoriesCompanion.insert(
                id: uuid.v4(),
                name: c.name,
                kind: c.kind,
                icon: c.icon,
                color: c.color,
                isBuiltIn: const Value(true),
                sortOrder: Value(index),
                createdAt: nowMs,
                updatedAt: nowMs,
            ),
        for (final (index, c) in defaultIncomeCategories.indexed)
            CategoriesCompanion.insert(
                id: uuid.v4(),
                name: c.name,
                kind: c.kind,
                icon: c.icon,
                color: c.color,
                isBuiltIn: const Value(true),
                sortOrder: Value(index),
                createdAt: nowMs,
                updatedAt: nowMs,
            ),
    ];
}

/// Создаёт стартовые данные, если счётов ещё нет (идемпотентно).
Future<void> seedIfEmpty(AppDatabase db) async {
    final existing = await (db.select(db.accounts)..limit(1)).get();
    if (existing.isNotEmpty) return;

    final now = DateTime.now().millisecondsSinceEpoch;

    await db.batch((batch) {
        batch.insertAll(db.accounts, seedAccountRows(nowMs: now));
        batch.insertAll(db.categories, seedCategoryRows(nowMs: now));
    });
}
