/// Срез балансов приложения на момент запроса (SPEC 4.1).
class BalanceSnapshot {
    const BalanceSnapshot({
        required this.localBalanceMinor,
        required this.mainAccountId,
        required this.bufferAccountId,
        required this.accountBalancesMinor,
    });

    /// Локальный баланс — главный показатель приложения (копейки).
    final int localBalanceMinor;

    final String mainAccountId;
    final String bufferAccountId;

    /// Баланс каждого живого счёта (копейки), включая initialBalance
    /// обычных счетов; локальный баланс не входит.
    final Map<String, int> accountBalancesMinor;

    /// Баланс конкретного счёта (0, если счёт неизвестен).
    int balanceOf(String accountId) => accountBalancesMinor[accountId] ?? 0;
}
