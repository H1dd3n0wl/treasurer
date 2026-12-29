import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:treasurer/data/repositories/drift_accounts_repository.dart';
import 'package:treasurer/data/repositories/drift_backup_repository.dart';
import 'package:treasurer/data/repositories/drift_balance_repository.dart';
import 'package:treasurer/data/repositories/drift_categories_repository.dart';
import 'package:treasurer/data/repositories/drift_daily_rate_repository.dart';
import 'package:treasurer/data/repositories/drift_settings_repository.dart';
import 'package:treasurer/data/repositories/drift_transactions_repository.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/backup_repository.dart';
import 'package:treasurer/domain/repositories/balance_repository.dart';
import 'package:treasurer/domain/repositories/categories_repository.dart';
import 'package:treasurer/domain/repositories/daily_rate_repository.dart';
import 'package:treasurer/domain/repositories/settings_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

import 'package:treasurer/presentation/providers/database_provider.dart';

/// DI-провайдеры репозиториев: домен зависит только от интерфейсов,
/// здесь подставляются drift-реализации (SPEC 2, 6).
///
/// В тестах весь этот блок заменяется override'ами на fake-репозитории.

final accountsRepositoryProvider = Provider<AccountsRepository>(
    (ref) => DriftAccountsRepository(ref.watch(databaseProvider)),
);

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
    (ref) => DriftCategoriesRepository(ref.watch(databaseProvider)),
);

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
    (ref) => DriftTransactionsRepository(ref.watch(databaseProvider)),
);

final dailyRateRepositoryProvider = Provider<DailyRateRepository>(
    (ref) => DriftDailyRateRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
    (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final balanceRepositoryProvider = Provider<BalanceRepository>(
    (ref) => DriftBalanceRepository(
        ref.watch(accountsRepositoryProvider),
        ref.watch(transactionsRepositoryProvider),
    ),
);

final backupRepositoryProvider = Provider<BackupRepository>(
    (ref) => DriftBackupRepository(
        ref.watch(databaseProvider),
        ref.watch(transactionsRepositoryProvider),
    ),
);
