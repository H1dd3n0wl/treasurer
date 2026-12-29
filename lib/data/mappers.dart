import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/entities/daily_rate.dart';
import 'package:treasurer/domain/entities/operation.dart';

import 'package:treasurer/data/database/app_database.dart';

/// Преобразование строк БД (drift) в доменные сущности.
/// Единственное место, где встречаются оба мира — строки drift и домен (SPEC 2).

extension AccountRowMapping on AccountRow {
    Account toDomain() => Account(
        id: id,
        name: name,
        kind: AccountKind.values.byName(kind),
        icon: icon,
        color: color,
        initialBalanceMinor: initialBalance,
        isArchived: isArchived,
        sortOrder: sortOrder,
        createdAtMs: createdAt,
        deletedAt: deletedAt,
    );
}

extension CategoryRowMapping on CategoryRow {
    Category toDomain() => Category(
        id: id,
        name: name,
        kind: CategoryKind.values.byName(kind),
        icon: icon,
        color: color,
        isBuiltIn: isBuiltIn,
        isHidden: isHidden,
        sortOrder: sortOrder,
        deletedAt: deletedAt,
    );
}

extension TransactionRowMapping on TransactionRow {
    TxOperation toDomain() => TxOperation(
        id: id,
        type: OperationType.values.byName(type),
        amountMinor: amount,
        accountId: accountId,
        accountToId: accountToId,
        amountToMinor: amountTo,
        categoryId: categoryId,
        dateMs: date,
        accrualDateMs: accrualDate,
        note: note,
    );
}

extension DailyRateRowMapping on DailyRateRow {
    DailyRateRecord toDomain() => DailyRateRecord(
        id: id,
        rateMinor: rate,
        effectiveFromMs: effectiveFrom,
    );
}
