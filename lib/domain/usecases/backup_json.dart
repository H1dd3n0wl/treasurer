import 'package:treasurer/domain/repositories/backup_repository.dart';

/// Полный бэкап JSON (PRD 6.5, SPEC 8.2).
class BackupJson {
    BackupJson({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    /// Возвращает полный путь к созданному файлу (показывается в настройках).
    Future<String> call() => _backup.createBackup();
}
