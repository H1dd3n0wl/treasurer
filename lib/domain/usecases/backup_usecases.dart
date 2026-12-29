import 'package:treasurer/domain/repositories/backup_repository.dart';

/// Экспорт операций в CSV (PRD 6.5, SPEC 8.1).
class ExportCsv {
    ExportCsv({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    /// Возвращает полный путь к созданному файлу (показывается в настройках).
    Future<String> call() => _backup.exportCsv();
}

/// Полный бэкап JSON (PRD 6.5, SPEC 8.2).
class BackupJson {
    BackupJson({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    Future<String> call() => _backup.createBackup();
}

/// Восстановление из JSON-бэкапа (PRD 6.5, SPEC 8.2): полная замена
/// данных с подтверждением (подтверждение — на стороне UI).
class RestoreJson {
    RestoreJson({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    /// [filePath] выбирается пользователем через системный диалог.
    Future<RestoreSummary> call(String filePath) =>
        _backup.restore(filePath);
}
