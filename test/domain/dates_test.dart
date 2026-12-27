import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/utils/dates.dart';

/// Тесты утилит дат: границы локальных суток и переходы между днями.
void main() {
    test('localMidnight отбрасывает время', () {
        final moment = DateTime(2026, 12, 10, 15, 42, 17, 500);
        final midnight = localMidnight(moment);
        expect(midnight.year, 2026);
        expect(midnight.month, 12);
        expect(midnight.day, 10);
        expect(midnight.hour, 0);
        expect(midnight.minute, 0);
        expect(midnight.second, 0);
        expect(midnight.millisecond, 0);
    });

    test('localMidnightMs согласован с localMidnight', () {
        final moment = DateTime(2026, 1, 2, 3, 4);
        expect(localMidnightMs(moment),
            localMidnight(moment).millisecondsSinceEpoch);
    });

    test('nextDay переходит через границу месяца', () {
        final next = nextDay(DateTime(2026, 11, 30));
        expect(next.year, 2026);
        expect(next.month, 12);
        expect(next.day, 1);
    });

    test('nextDay переходит через границу года', () {
        final next = nextDay(DateTime(2026, 12, 31));
        expect(next.year, 2027);
        expect(next.month, 1);
        expect(next.day, 1);
    });

    test('nextDay от полуночи даёт полночь следующего дня', () {
        final next = nextDay(DateTime(2026, 2, 28));
        expect(next.day, 1);
        expect(next.month, 3); // 2026 — не високосный
    });

    test('isSameLocalDay сравнивает календарные дни', () {
        expect(
            isSameLocalDay(DateTime(2026, 12, 10, 1, 0), DateTime(2026, 12, 10, 23, 0)),
            isTrue,
        );
        expect(
            isSameLocalDay(DateTime(2026, 12, 10, 23, 59), DateTime(2026, 12, 11, 0, 1)),
            isFalse,
        );
    });
}
