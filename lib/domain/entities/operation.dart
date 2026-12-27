/// Тип финансовой операции (SPEC 3.2).
enum OperationType { expense, income, transfer, accrual }

/// Операция из единого журнала (ledger) — доменная сущность.
class TxOperation {
    const TxOperation({
        required this.id,
        required this.type,
        required this.amountMinor,
        required this.accountId,
        this.accountToId,
        this.amountToMinor,
        this.categoryId,
        required this.dateMs,
        this.accrualDateMs,
        this.note,
    });

    final String id;
    final OperationType type;

    /// Сумма в копейках, всегда > 0 (SPEC 3.4).
    final int amountMinor;

    /// expense: счёт оплаты; income/accrual: счёт зачисления;
    /// transfer: счёт-источник.
    final String accountId;

    /// Только transfer: счёт назначения.
    final String? accountToId;

    /// Только transfer: сумма на счёте назначения (копейки).
    final int? amountToMinor;

    /// Обязательна для expense/income; валидация — на уровне usecases.
    final String? categoryId;

    /// Дата операции (epoch ms). Для accrual — локальная полночь дня начисления.
    final int dateMs;

    /// Только accrual: локальная полночь дня, ЗА который начислена норма.
    final int? accrualDateMs;

    final String? note;

    @override
    bool operator ==(Object other) => other is TxOperation && other.id == id;

    @override
    int get hashCode => id.hashCode;
}
