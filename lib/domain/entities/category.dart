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
        this.deletedAt,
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

    /// Момент мягкого удаления (epoch ms) или null — нужна аналитике,
    /// чтобы показывать имя и цвет удалённых категорий.
    final int? deletedAt;

    @override
    bool operator ==(Object other) => other is Category && other.id == id;

    @override
    int get hashCode => id.hashCode;
}
