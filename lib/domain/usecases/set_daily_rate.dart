import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/repositories/daily_rate_repository.dart';

/// Установить дневную норму (PRD 5.1, SPEC 4.2).
/// Новая норма действует с effectiveFrom (по умолчанию — с сегодняшнего дня);
/// история норм сохраняется целиком.
class SetDailyRate {
    SetDailyRate({required DailyRateRepository dailyRateRepository})
        : _rates = dailyRateRepository;

    final DailyRateRepository _rates;

    Future<void> call({required int rateMinor, DateTime? effectiveFrom}) async {
        if (rateMinor <= 0) {
            throw const DomainException('Норма должна быть больше нуля');
        }
        await _rates.addRate(
            rateMinor: rateMinor,
            effectiveFrom: effectiveFrom ?? DateTime.now(),
        );
    }
}
