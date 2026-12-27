/// Запись истории дневной нормы (SPEC 3.2).
class DailyRateRecord {
    const DailyRateRecord({
        required this.id,
        required this.rateMinor,
        required this.effectiveFromMs,
    });

    final String id;

    /// Норма в копейках в сутки.
    final int rateMinor;

    /// День начала действия — epoch ms локальной полуночи.
    final int effectiveFromMs;

    @override
    bool operator ==(Object other) => other is DailyRateRecord && other.id == id;

    @override
    int get hashCode => id.hashCode;
}
