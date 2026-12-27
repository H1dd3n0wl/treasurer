import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/usecases/modify_operations.dart';
import 'package:treasurer/domain/usecases/run_daily_accruals.dart';
import 'package:treasurer/domain/usecases/save_expense.dart';
import 'package:treasurer/domain/usecases/save_income.dart';
import 'package:treasurer/domain/usecases/save_transfer.dart';
import 'package:treasurer/domain/usecases/set_daily_rate.dart';
import 'package:treasurer/domain/usecases/set_negative_threshold.dart';

import 'repositories_providers.dart';

/// DI-провайдеры usecases (SPEC 5).
final runDailyAccrualsProvider = Provider<RunDailyAccruals>(
    (ref) => RunDailyAccruals(
        accountsRepository: ref.watch(accountsRepositoryProvider),
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        dailyRateRepository: ref.watch(dailyRateRepositoryProvider),
    ),
);

final saveExpenseProvider = Provider<SaveExpense>(
    (ref) => SaveExpense(
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        categoriesRepository: ref.watch(categoriesRepositoryProvider),
        accountsRepository: ref.watch(accountsRepositoryProvider),
    ),
);

final saveIncomeProvider = Provider<SaveIncome>(
    (ref) => SaveIncome(
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        categoriesRepository: ref.watch(categoriesRepositoryProvider),
        accountsRepository: ref.watch(accountsRepositoryProvider),
    ),
);

final saveTransferProvider = Provider<SaveTransfer>(
    (ref) => SaveTransfer(
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        accountsRepository: ref.watch(accountsRepositoryProvider),
    ),
);

final setDailyRateProvider = Provider<SetDailyRate>(
    (ref) => SetDailyRate(dailyRateRepository: ref.watch(dailyRateRepositoryProvider)),
);

final setNegativeThresholdProvider = Provider<SetNegativeThreshold>(
    (ref) => SetNegativeThreshold(
        settingsRepository: ref.watch(settingsRepositoryProvider),
    ),
);

final updateOperationProvider = Provider<UpdateOperation>(
    (ref) => UpdateOperation(
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        categoriesRepository: ref.watch(categoriesRepositoryProvider),
        accountsRepository: ref.watch(accountsRepositoryProvider),
    ),
);

final deleteOperationProvider = Provider<DeleteOperation>(
    (ref) => DeleteOperation(
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
    ),
);
