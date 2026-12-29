import 'package:drift/drift.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';

import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/mappers.dart';

/// Реализация AccountsRepository поверх drift (SPEC 5).
class DriftAccountsRepository implements AccountsRepository {
    DriftAccountsRepository(this._db);

    final AppDatabase _db;

    @override
    Future<List<Account>> getAllLive() async =>
        (await _db.accountsDao.getAllLive()).map((row) => row.toDomain()).toList();

    @override
    Future<Account?> getById(String id) async =>
        (await _db.accountsDao.getById(id))?.toDomain();

    @override
    Future<Account> getMain() async {
        for (final account in await getAllLive()) {
            if (account.kind == AccountKind.main) return account;
        }
        throw const DomainException('Основной счёт не найден');
    }

    @override
    Future<Account> getBuffer() async {
        for (final account in await getAllLive()) {
            if (account.kind == AccountKind.buffer) return account;
        }
        throw const DomainException('Буферный счёт не найден');
    }

    @override
    Future<void> add(Account account) {
        final now = DateTime.now().millisecondsSinceEpoch;
        return _db.accountsDao.insert(AccountsCompanion.insert(
            id: account.id,
            name: account.name,
            kind: account.kind.name,
            icon: account.icon,
            color: account.color,
            initialBalance: Value(account.initialBalanceMinor),
            sortOrder: Value(account.sortOrder),
            createdAt: now,
            updatedAt: now,
        ));
    }

    @override
    Future<void> update(Account account) {
        return _db.accountsDao.update(AccountsCompanion(
            id: Value(account.id),
            name: Value(account.name),
            kind: Value(account.kind.name),
            icon: Value(account.icon),
            color: Value(account.color),
            initialBalance: Value(account.initialBalanceMinor),
            sortOrder: Value(account.sortOrder),
            isArchived: Value(account.isArchived),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) =>
        _db.accountsDao.softDelete(id, timestampMs: at.millisecondsSinceEpoch);
}
