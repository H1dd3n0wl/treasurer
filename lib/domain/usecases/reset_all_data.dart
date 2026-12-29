import 'package:treasurer/domain/repositories/backup_repository.dart';

/// Полный сброс данных к состоянию первого запуска (решение владельца
/// от 29.12): удаляет все операции (включая мягко удалённые),
/// пользовательские счета и категории, историю дневной нормы; порог
/// допустимого минуса — 0, дата начала начислений — не задана.
/// Выполняется одной транзакцией в data-слое (BackupRepository).
class ResetAllData {
    ResetAllData({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    Future<RestoreSummary> call() => _backup.resetToSeed();
}
