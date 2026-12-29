import 'package:treasurer/domain/entities/daily_rate.dart';

/// Доступ к истории дневной нормы. Реализация поверх drift — этап 4 (SPEC 5).
abstract interface class DailyRateRepository {
    /// Норма, действующая на день: запись с максимальным effectiveFrom,
    /// не превышающим полночь этого дня; null — нормы на день нет.
    Future<DailyRateRecord?> getEffectiveAt(DateTime day);

    /// Вся история нормы, от старых записей к новым.
    Future<List<DailyRateRecord>> getHistory();

    /// Добавить норму, действующую с effectiveFrom (обычно — с сегодняшнего дня).
    Future<void> addRate({required int rateMinor, required DateTime effectiveFrom});
}
