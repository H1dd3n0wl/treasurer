// Утилиты для работы с датами.
//
// Границы суток считаются в ЛОКАЛЬНОЙ таймзоне устройства (SPEC 4.2):
// «день» — интервал от локальной полуночи до полуночи следующего дня.
// Все арифметические переходы между днями — через конструкторы DateTime,
// что безопасно на границах месяцев и годов.

/// Локальная полночь дня, в который попадает момент.
DateTime localMidnight(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

/// Epoch ms локальной полуночи дня момента.
int localMidnightMs(DateTime moment) =>
    localMidnight(moment).millisecondsSinceEpoch;

/// Полночь следующего дня (безопасно на границах месяцев/годов).
DateTime nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

/// Принадлежат ли два момента одному локальному дню.
bool isSameLocalDay(DateTime a, DateTime b) =>
    localMidnight(a) == localMidnight(b);
