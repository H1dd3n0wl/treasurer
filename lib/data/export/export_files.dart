import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:treasurer/core/utils/dates.dart';

/// Общие правила размещения и именования файлов экспорта (SPEC 8.1, 8.2).
/// Единственный источник — и для CSV, и для JSON-бэкапа.

/// Каталог экспорта: предпочтительно внешнее хранилище приложения
/// (`Android/data/<pkg>/files/exports`) — оно видно в файловом менеджере;
/// на других платформах — documents.
Future<Directory> exportsDirectory() async {
    final dirs = await getExternalStorageDirectories();
    final base = (dirs != null && dirs.isNotEmpty)
        ? dirs.first
        : await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}exports');
    if (!dir.existsSync()) {
        dir.createSync(recursive: true);
    }
    return dir;
}

/// Имя файла экспорта с меткой времени:
/// `<prefix>_YYYY-MM-DD_HHmm.<extension>` (SPEC 8.1, 8.2).
String timestampedFileName({
    required String prefix,
    required DateTime at,
    required String extension,
}) =>
    '$prefix'
    '${at.year}-${twoDigits(at.month)}-${twoDigits(at.day)}'
    '_${twoDigits(at.hour)}${twoDigits(at.minute)}'
    '.$extension';
