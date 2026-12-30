import 'package:drift/drift.dart';

import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';

import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/mappers.dart';

/// Реализация TransactionsRepository поверх drift (SPEC 5).
class DriftTransactionsRepository implements TransactionsRepository {
    DriftTransactionsRepository(this._db);

    final AppDatabase _db;

    @override
    Future<List<TxOperation>> getAllLive() async =>
        (await _db.transactionsDao.getAllLive()).map((row) => row.toDomain()).toList();

    @override
    Future<List<TxOperation>> getRecentLive({required int limit}) async =>
        (await _db.transactionsDao.getRecentLive(limit: limit))
            .map((row) => row.toDomain())
            .toList();

    @override
    Future<int> sumExpenses({
        required int fromMsInclusive,
        required int toMsExclusive,
    }) =>
        _db.transactionsDao.sumExpensesBetween(
            fromMsInclusive: fromMsInclusive,
            toMsExclusive: toMsExclusive,
        );

    @override
    Future<TxOperation?> getById(String id) async =>
        (await _db.transactionsDao.getById(id))?.toDomain();

    @override
    Future<bool> hasAnyForAccount(String accountId) =>
        _db.transactionsDao.hasAnyForAccount(accountId);

    @override
    Future<bool> hasAnyForCategory(String categoryId) =>
        _db.transactionsDao.hasAnyForCategory(categoryId);

    @override
    Future<void> deleteAllAccruals() =>
        _db.transactionsDao.deleteAllAccruals();

    @override
    Future<void> add(TxOperation operation) {
        final now = DateTime.now().millisecondsSinceEpoch;
        return _db.transactionsDao.insert(TransactionsCompanion.insert(
            id: operation.id,
            type: operation.type.name,
            amount: operation.amountMinor,
            accountId: operation.accountId,
            date: operation.dateMs,
            createdAt: now,
            updatedAt: now,
            accountToId: _optional(operation.accountToId),
            amountTo: _optional(operation.amountToMinor),
            categoryId: _optional(operation.categoryId),
            accrualDate: _optional(operation.accrualDateMs),
            note: _optional(operation.note),
        ));
    }

    @override
    Future<void> update(TxOperation operation) {
        // Nullable-поля передаём как Value(null)/Value(...) — чтобы явная
        // очистка поля (например, удаление комментария) записывала NULL.
        return _db.transactionsDao.update(TransactionsCompanion(
            id: Value(operation.id),
            type: Value(operation.type.name),
            amount: Value(operation.amountMinor),
            accountId: Value(operation.accountId),
            accountToId: Value(operation.accountToId),
            amountTo: Value(operation.amountToMinor),
            categoryId: Value(operation.categoryId),
            date: Value(operation.dateMs),
            accrualDate: Value(operation.accrualDateMs),
            note: Value(operation.note),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) =>
        _db.transactionsDao.softDelete(id, timestampMs: at.millisecondsSinceEpoch);
}

/// Optional-параметр companion.insert: absent — не трогать (NULL), иначе значение.
Value<T?> _optional<T extends Object>(T? value) =>
    value == null ? const Value.absent() : Value(value);
