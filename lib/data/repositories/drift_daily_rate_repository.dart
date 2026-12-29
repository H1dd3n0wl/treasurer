import 'package:uuid/uuid.dart';

import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/repositories/daily_rate_repository.dart';

import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/mappers.dart';

/// Реализация DailyRateRepository поверх drift (SPEC 5).
class DriftDailyRateRepository implements DailyRateRepository {
    DriftDailyRateRepository(this._db);

    final AppDatabase _db;
    final _uuid = const Uuid();

    @override
    Future<DailyRateRecord?> getEffectiveAt(DateTime day) async =>
        (await _db.dailyRateDao.getEffectiveAt(localMidnightMs(day)))?.toDomain();

    @override
    Future<List<DailyRateRecord>> getHistory() async =>
        (await _db.dailyRateDao.getAll()).map((row) => row.toDomain()).toList();

    @override
    Future<void> addRate({
        required int rateMinor,
        required DateTime effectiveFrom,
    }) {
        final now = DateTime.now().millisecondsSinceEpoch;
        return _db.dailyRateDao.insert(DailyRateHistoryCompanion.insert(
            id: _uuid.v4(),
            rate: rateMinor,
            effectiveFrom: localMidnightMs(effectiveFrom),
            createdAt: now,
            updatedAt: now,
        ));
    }
}
