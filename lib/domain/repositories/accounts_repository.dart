import 'package:treasurer/domain/entities/account.dart';

/// Доступ к счетам. Реализация поверх drift — этап 4 (SPEC 5).
abstract interface class AccountsRepository {
    /// Все живые счета, отсортированные по sortOrder.
    Future<List<Account>> getAllLive();

    /// Счёт по id, включая «мягко удалённый».
    Future<Account?> getById(String id);

    /// Основной счёт; DomainException, если не найден.
    Future<Account> getMain();

    /// Буферный счёт; DomainException, если не найден.
    Future<Account> getBuffer();

    Future<void> add(Account account);

    Future<void> update(Account account);

    /// Мягкое удаление (deletedAt), физических удалений нет (SPEC 10).
    Future<void> softDelete(String id, {required DateTime at});
}
