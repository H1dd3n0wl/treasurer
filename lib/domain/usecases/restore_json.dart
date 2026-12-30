import 'package:treasurer/domain/repositories/backup_repository.dart';

/// Восстановление из JSON-бэкапа (PRD 6.5, SPEC 8.2): полная замена
/// данных с подтверждением (подтверждение — на стороне UI).
class RestoreJson {
    RestoreJson({required BackupRepository backupRepository})
        : _backup = backupRepository;

    final BackupRepository _backup;

    /// [filePath] выбирается пользователем через системный диалог.
    Future<RestoreSummary> call(String filePath) => _backup.restore(filePath);
}
