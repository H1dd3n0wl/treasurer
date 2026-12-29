import 'package:drift/drift.dart';

import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/domain/repositories/categories_repository.dart';

import 'package:treasurer/data/database/app_database.dart';
import 'package:treasurer/data/mappers.dart';

/// Реализация CategoriesRepository поверх drift (SPEC 5).
class DriftCategoriesRepository implements CategoriesRepository {
    DriftCategoriesRepository(this._db);

    final AppDatabase _db;

    @override
    Future<List<Category>> getAllLive() async =>
        (await _db.categoriesDao.getAllLive()).map((row) => row.toDomain()).toList();

    @override
    Future<List<Category>> getAllIncludingDeleted() async =>
        (await _db.categoriesDao.getAllIncludingDeleted())
            .map((row) => row.toDomain())
            .toList();

    @override
    Future<List<Category>> getByKind(CategoryKind kind) async =>
        (await _db.categoriesDao.getByKind(kind.name))
            .map((row) => row.toDomain())
            .toList();

    @override
    Future<Category?> getById(String id) async =>
        (await _db.categoriesDao.getById(id))?.toDomain();

    @override
    Future<void> add(Category category) {
        final now = DateTime.now().millisecondsSinceEpoch;
        return _db.categoriesDao.insert(CategoriesCompanion.insert(
            id: category.id,
            name: category.name,
            kind: category.kind.name,
            icon: category.icon,
            color: category.color,
            isBuiltIn: Value(category.isBuiltIn),
            isHidden: Value(category.isHidden),
            sortOrder: Value(category.sortOrder),
            createdAt: now,
            updatedAt: now,
        ));
    }

    @override
    Future<void> update(Category category) {
        return _db.categoriesDao.update(CategoriesCompanion(
            id: Value(category.id),
            name: Value(category.name),
            kind: Value(category.kind.name),
            icon: Value(category.icon),
            color: Value(category.color),
            isBuiltIn: Value(category.isBuiltIn),
            isHidden: Value(category.isHidden),
            sortOrder: Value(category.sortOrder),
            deletedAt: Value(category.deletedAt),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
    }

    @override
    Future<void> softDelete(String id, {required DateTime at}) =>
        _db.categoriesDao.softDelete(id, timestampMs: at.millisecondsSinceEpoch);

    @override
    Future<void> hardDelete(String id) => _db.categoriesDao.hardDelete(id);
}
