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

    /// Полный сброс к состоянию первого запуска (решение владельца
    /// от 29.12): удаляет все операции (включая мягко удалённые),
    /// все счета и категории, историю дневной нормы; порог допустимого
    /// минуса — 0, дата начала начислений — не задана (точка старта —
    /// новый день создания основных счетов). Настройка уведомлений
    /// сохраняется — это предпочтение пользователя, а не данные учёта.
    /// Всё в одной транзакции. Возвращает сводные счётчики.
    Future<RestoreSummary> resetToSeed();
}
