import 'package:treasurer/domain/repositories/backup_repository.dart';

/// Экспорт операций в CSV (PRD 6.5, SPEC 8.1).
class ExportCsv {
    ExportCsv({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    /// Возвращает полный путь к созданному файлу (показывается в настройках).
    Future<String> call() => _backup.exportCsv();
}
