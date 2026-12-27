/// Итог восстановления из бэкапа.
class RestoreSummary {
    const RestoreSummary({
        required this.schemaVersion,
        required this.accountCount,
        required this.categoryCount,
        required this.transactionCount,
    });

    final int schemaVersion;
    final int accountCount;
    final int categoryCount;
    final int transactionCount;
}

/// Экспорт и резервное копирование (SPEC 8). Реализация — data layer
/// (drift_backup_repository.dart): собирает данные из БД, формирует файлы,
/// выполняет транзакционную замену при восстановлении.
abstract interface class BackupRepository {
    /// CSV со всеми живыми операциями; возвращает полный путь к файлу.
    Future<String> exportCsv();

    /// Полный бэкап JSON; возвращает полный путь к файлу.
    Future<String> createBackup();

    /// Восстановление из JSON-файла: полная замена данных в одной
    /// транзакции. Бэкап более новой schemaVersion отклоняется.
    Future<RestoreSummary> restore(String filePath);

    /// Восстановление из строки JSON — используется тестами и restore().
    Future<RestoreSummary> restoreFromContent(String content);
}
