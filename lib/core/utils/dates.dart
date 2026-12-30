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

/// Лежит ли дата в будущем (завтра и позже относительно сегодняшнего дня).
/// Операции с датой в будущем запрещены (PRD 6.1).
bool isFutureLocalDate(DateTime date) =>
    localMidnight(date).isAfter(localMidnight(DateTime.now()));

/// «10.12» — короткая дата для списков операций.
String formatDayMonth(DateTime date) =>
    '${twoDigits(date.day)}.${twoDigits(date.month)}';

/// «28.12 – 03.01» — диапазон дат для записей начислений (период);
/// если начало и конец совпадают — одна дата «28.12».
String formatDayMonthRange(DateTime start, DateTime end) {
    final from = formatDayMonth(start);
    final to = formatDayMonth(end);
    return from == to ? from : '$from – $to';
}

/// «10.12.2026» — полная дата.
String formatDate(DateTime date) =>
    '${formatDayMonth(date)}.${date.year}';

/// Двузначное число с ведущим нулём («07»).
String twoDigits(int value) => value.toString().padLeft(2, '0');

/// Нижняя граница выбора дат во всех пикерах: данных раньше 2020 года
/// в приложении не бывает. Единая константа вместо размноженного
/// DateTime(2020) по экранам.
final DateTime kFirstSelectableDate = DateTime(2020);
