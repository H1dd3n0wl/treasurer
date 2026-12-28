import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:treasurer/data/database/app_database.dart';

/// Сборка и разбор JSON-бэкапа (PRD 6.5, SPEC 8.2).
/// Ключи в JSON совпадают с полями таблиц SPEC 3.2 (snake_case).
class JsonBackupCodec {
    const JsonBackupCodec();

    Map<String, dynamic> build({
        required int schemaVersion,
        required List<AccountRow> accounts,
        required List<CategoryRow> categories,
        required List<TransactionRow> transactions,
        required List<DailyRateRow> rates,
        required List<AppSettingRow> settings,
        required DateTime exportedAt,
    }) {
        return {
            'app': 'treasurer',
            'schemaVersion': schemaVersion,
            'exportedAt': exportedAt.toIso8601String(),
            'accounts': [for (final a in accounts) _account(a)],
            'categories': [for (final c in categories) _category(c)],
            'transactions': [for (final t in transactions) _transaction(t)],
            'dailyRateHistory': [for (final r in rates) _rate(r)],
            'settings': [
                for (final s in settings) {'key': s.key, 'value': s.value},
            ],
        };
    }

    String encode(Map<String, dynamic> backup) =>
        const JsonEncoder.withIndent('  ').convert(backup);

    Map<String, dynamic> decode(String content) =>
        jsonDecode(content) as Map<String, dynamic>;

    Map<String, dynamic> _account(AccountRow a) => {
        'id': a.id,
        'name': a.name,
        'kind': a.kind,
        'icon': a.icon,
        'color': a.color,
        'initialBalance': a.initialBalance,
        'currencyCode': a.currencyCode,
        'sortOrder': a.sortOrder,
        'isArchived': a.isArchived,
        'createdAt': a.createdAt,
        'updatedAt': a.updatedAt,
        'deletedAt': a.deletedAt,
    };

    Map<String, dynamic> _category(CategoryRow c) => {
        'id': c.id,
        'name': c.name,
        'kind': c.kind,
        'icon': c.icon,
        'color': c.color,
        'isBuiltIn': c.isBuiltIn,
        'isHidden': c.isHidden,
        'sortOrder': c.sortOrder,
        'createdAt': c.createdAt,
        'updatedAt': c.updatedAt,
        'deletedAt': c.deletedAt,
    };

    Map<String, dynamic> _transaction(TransactionRow t) => {
        'id': t.id,
        'type': t.type,
        'amount': t.amount,
        'accountId': t.accountId,
        'accountToId': t.accountToId,
        'amountTo': t.amountTo,
        'categoryId': t.categoryId,
        'date': t.date,
        'accrualDate': t.accrualDate,
        'note': t.note,
        'createdAt': t.createdAt,
        'updatedAt': t.updatedAt,
        'deletedAt': t.deletedAt,
    };

    Map<String, dynamic> _rate(DailyRateRow r) => {
        'id': r.id,
        'rate': r.rate,
        'effectiveFrom': r.effectiveFrom,
        'createdAt': r.createdAt,
        'updatedAt': r.updatedAt,
    };
}

/// Каталог экспорта (SPEC 8.1): внешнее хранилище приложения, если
/// доступно (видно в файловом менеджере), иначе — documents.
Future<Directory> exportsDirectory() async {
    final dirs = await getExternalStorageDirectories();
    final base =
        (dirs != null && dirs.isNotEmpty) ? dirs.first : await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}exports');
    if (!dir.existsSync()) {
        dir.createSync(recursive: true);
    }
    return dir;
}

String _pad(int value) => value.toString().padLeft(2, '0');

/// Имя файла бэкапа: treasurer_backup_YYYY-MM-DD_HHmm.json (SPEC 8.2).
String backupFileName(DateTime at) => 'treasurer_backup_'
    '${at.year}-${_pad(at.month)}-${_pad(at.day)}'
    '_${_pad(at.hour)}${_pad(at.minute)}.json';
