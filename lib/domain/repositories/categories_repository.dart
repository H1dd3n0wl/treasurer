import 'package:treasurer/domain/entities/category.dart';

/// Доступ к категориям. Реализация поверх drift — этап 4 (SPEC 5).
abstract interface class CategoriesRepository {
    /// Все живые категории, отсортированные по sortOrder.
    Future<List<Category>> getAllLive();

    /// Все категории, ВКЛЮЧАЯ мягко удалённые — для отображения имён
    /// в старых операциях.
    Future<List<Category>> getAllIncludingDeleted();

    /// Живые категории одного типа ('expense' | 'income').
    Future<List<Category>> getByKind(CategoryKind kind);

    /// Категория по id, включая «мягко удалённую».
    Future<Category?> getById(String id);

    Future<void> add(Category category);

    Future<void> update(Category category);

    /// Мягкое удаление пользовательских категорий; встроенные только
    /// скрываются через update(isHidden) (PRD 6.3).
    Future<void> softDelete(String id, {required DateTime at});

    /// ФИЗИЧЕСКОЕ удаление строки — для категорий, по которым нет
    /// ни одной операции (PRD 6.3).
    Future<void> hardDelete(String id);
}
