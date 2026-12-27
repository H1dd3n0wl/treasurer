/// Тип категории: расходная или доходная.
enum CategoryKind { expense, income }

/// Категория — доменная сущность (SPEC 3.2).
class Category {
    const Category({
        required this.id,
        required this.name,
        required this.kind,
        required this.icon,
        required this.color,
        required this.isBuiltIn,
        required this.isHidden,
        required this.sortOrder,
    });

    final String id;
    final String name;
    final CategoryKind kind;
    final String icon; // имя иконки Material
    final int color; // ARGB

    /// Встроенную категорию нельзя удалить физически (PRD 6.3).
    final bool isBuiltIn;

    /// «Скрыть» вместо удаления.
    final bool isHidden;
    final int sortOrder;

    @override
    bool operator ==(Object other) => other is Category && other.id == id;

    @override
    int get hashCode => id.hashCode;
}
