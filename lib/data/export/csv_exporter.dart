import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/operation.dart';

/// Формирование CSV-файла операций (PRD 6.5, SPEC 8.1):
/// разделитель «;», десятичная запятая, UTF-8 с BOM (совместимость с Excel),
/// только живые операции.
class CsvExporter {
    const CsvExporter();

    static const _header = 'Дата;Тип;Сумма;Счёт;Категория;Комментарий';
    static const _bom = '\uFEFF';

    String _typeLabel(OperationType type) => switch (type) {
        OperationType.expense => 'расход',
        OperationType.income => 'доход',
        OperationType.transfer => 'перевод',
        OperationType.accrual => 'начисление',
    };

    String _accountCell(TxOperation op, Map<String, String> accountNames) {
        if (op.type == OperationType.transfer) {
            final from = accountNames[op.accountId] ?? op.accountId;
            final to = accountNames[op.accountToId ?? ''] ?? op.accountToId ?? '';
            return '$from → $to';
        }
        return accountNames[op.accountId] ?? op.accountId;
    }

    String _escape(String value) {
        final clean = value.replaceAll('\n', ' ').replaceAll('\r', ' ');
        if (clean.contains(';') || clean.contains('"') || clean.contains('\n')) {
            return '"${clean.replaceAll('"', '""')}"';
        }
        return clean;
    }

    String _pad(int value) => value.toString().padLeft(2, '0');

    /// Строит содержимое CSV. [accountNames]/[categoryNames] включают
    /// удалённые сущности — старые операции сохраняют имена.
    String build({
        required List<TxOperation> operations,
        required Map<String, String> accountNames,
        required Map<String, String> categoryNames,
    }) {
        final buffer = StringBuffer('$_bom$_header\r\n');
        for (final op in operations) {
            final date = DateTime.fromMillisecondsSinceEpoch(op.dateMs);
            final dateText =
                '${date.year}-${_pad(date.month)}-${_pad(date.day)} '
                '${_pad(date.hour)}:${_pad(date.minute)}';
            final amount = formatMinor(op.amountMinor);
            final category = op.categoryId == null
                ? ''
                : categoryNames[op.categoryId] ?? '';
            final note = op.note ?? '';

            buffer.write([
                dateText,
                _typeLabel(op.type),
                amount,
                _escape(_accountCell(op, accountNames)),
                _escape(category),
                _escape(note),
            ].join(';'));
            buffer.write('\r\n');
        }
        return buffer.toString();
    }

    /// Каталог экспорта (SPEC 8.1): предпочтительно внешнее хранилище
    /// приложения (`Android/data/<pkg>/files/exports`) — оно видно
    /// в файловом менеджере; на других платформах — documents.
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

    /// Записывает CSV в файл с меткой времени; возвращает полный путь.
    /// BOM уже входит в [content] первым символом.
    Future<String> write(String content, {DateTime? at}) async {
        final moment = at ?? DateTime.now();
        final fileName = 'treasurer_'
            '${moment.year}-${_pad(moment.month)}-${_pad(moment.day)}'
            '_${_pad(moment.hour)}${_pad(moment.minute)}.csv';
        final dir = await exportsDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsString(content, encoding: utf8);
        return file.path;
    }
}
