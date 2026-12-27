/// Вид счёта: основной (с дневной нормой), буферный или обычный.
enum AccountKind { main, buffer, regular }

/// Счёт (кошелёк) — доменная сущность (SPEC 3.2).
class Account {
    const Account({
        required this.id,
        required this.name,
        required this.kind,
        required this.icon,
        required this.color,
        this.initialBalanceMinor = 0,
        required this.isArchived,
        required this.sortOrder,
        required this.createdAtMs,
    });

    final String id;
    final String name;
    final AccountKind kind;
    final String icon; // имя иконки Material
    final int color; // ARGB

    /// Начальный баланс (копейки) — только для regular; в локальный баланс
    /// не входит (PRD 6.2).
    final int initialBalanceMinor;
    final bool isArchived;
    final int sortOrder;

    /// Момент создания (epoch ms). Для основного счёта это точка старта
    /// начислений дневной нормы (SPEC 4.2).
    final int createdAtMs;

    bool get isMain => kind == AccountKind.main;
    bool get isBuffer => kind == AccountKind.buffer;

    @override
    bool operator ==(Object other) => other is Account && other.id == id;

    @override
    int get hashCode => id.hashCode;
}
