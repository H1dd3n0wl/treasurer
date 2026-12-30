import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/domain/usecases/backup_json.dart';
import 'package:treasurer/domain/usecases/check_threshold_alert.dart';
import 'package:treasurer/domain/usecases/close_minus_from_buffer.dart';
import 'package:treasurer/domain/usecases/delete_category.dart';
import 'package:treasurer/domain/usecases/delete_operation.dart';
import 'package:treasurer/domain/usecases/export_csv.dart';
import 'package:treasurer/domain/usecases/reset_all_data.dart';
import 'package:treasurer/domain/usecases/restore_json.dart';
import 'package:treasurer/domain/usecases/run_daily_accruals.dart';
import 'package:treasurer/domain/usecases/save_category.dart';
import 'package:treasurer/domain/usecases/save_expense.dart';
import 'package:treasurer/domain/usecases/save_income.dart';
import 'package:treasurer/domain/usecases/save_transfer.dart';
import 'package:treasurer/domain/usecases/set_daily_rate.dart';
import 'package:treasurer/domain/usecases/set_negative_threshold.dart';
import 'package:treasurer/domain/usecases/update_operation.dart';

import 'package:treasurer/presentation/providers/notifications_providers.dart';
import 'package:treasurer/presentation/providers/repositories_providers.dart';

/// DI-провайдеры usecases (SPEC 5).
final runDailyAccrualsProvider = Provider<RunDailyAccruals>(
    (ref) => RunDailyAccruals(
        accountsRepository: ref.watch(accountsRepositoryProvider),
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
        dailyRateRepository: ref.watch(dailyRateRepositoryProvider),
        settingsRepository: ref.watch(settingsRepositoryProvider),
    ),
);

final checkThresholdAlertProvider = Provider<CheckThresholdAlert>(
    (ref) => CheckThresholdAlert(
        balanceRepository: ref.watch(balanceRepositoryProvider),
        settingsRepository: ref.watch(settingsRepositoryProvider),
        alertSender: ref.watch(thresholdAlertSenderProvider),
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

final closeMinusFromBufferProvider = Provider<CloseMinusFromBuffer>(
    (ref) => CloseMinusFromBuffer(
        balanceRepository: ref.watch(balanceRepositoryProvider),
        saveTransfer: ref.watch(saveTransferProvider),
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
        accountsRepository: ref.watch(accountsRepositoryProvider),
    ),
);

final setDailyRateProvider = Provider<SetDailyRate>(
    (ref) =>
            SetDailyRate(dailyRateRepository: ref.watch(dailyRateRepositoryProvider)),
);

final setNegativeThresholdProvider = Provider<SetNegativeThreshold>(
    (ref) => SetNegativeThreshold(
        settingsRepository: ref.watch(settingsRepositoryProvider),
    ),
);

final saveCategoryProvider = Provider<SaveCategory>(
    (ref) => SaveCategory(
        categoriesRepository: ref.watch(categoriesRepositoryProvider),
    ),
);

final deleteCategoryProvider = Provider<DeleteCategory>(
    (ref) => DeleteCategory(
        categoriesRepository: ref.watch(categoriesRepositoryProvider),
        transactionsRepository: ref.watch(transactionsRepositoryProvider),
    ),
);

final exportCsvProvider = Provider<ExportCsv>(
    (ref) => ExportCsv(backupRepository: ref.watch(backupRepositoryProvider)),
);

final backupJsonProvider = Provider<BackupJson>(
    (ref) => BackupJson(backupRepository: ref.watch(backupRepositoryProvider)),
);

final restoreJsonProvider = Provider<RestoreJson>(
    (ref) => RestoreJson(backupRepository: ref.watch(backupRepositoryProvider)),
);

final resetAllDataProvider = Provider<ResetAllData>(
    (ref) => ResetAllData(backupRepository: ref.watch(backupRepositoryProvider)),
);
