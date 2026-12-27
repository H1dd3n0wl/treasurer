import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/usecases/run_daily_accruals.dart';

import 'repositories_providers.dart';

/// DI-провайдеры usecases (SPEC 5).
final runDailyAccrualsProvider = Provider<RunDailyAccruals>(
    (ref) => RunDailyAccruals(
        accountsRepository: ref.watch(accountsRepositoryProvider),
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        dailyRateRepository: ref.watch(dailyRateRepositoryProvider),
    ),
);
