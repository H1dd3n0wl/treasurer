// Утилиты для денег: суммы хранятся в целых копейках (SPEC 3.1),
// на экранах отображаются в формате «1 234,56» (без символа валюты, PRD 8).

/// Форматирует копейки в строку «1 234,56» (разделитель групп — неразрывный пробел).
String formatMinor(int minor) {
    final isNegative = minor < 0;
    final abs = minor.abs();
    final rubles = abs ~/ 100;
    final cents = (abs % 100).toString().padLeft(2, '0');
    final grouped = _groupThousands(rubles.toString());
    return '${isNegative ? '-' : ''}$grouped,$cents';
}

String _groupThousands(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
        buffer.write(digits[i]);
        final remaining = digits.length - i - 1;
        if (remaining > 0 && remaining % 3 == 0) {
            buffer.write('\u00A0');
        }
    }
    return buffer.toString();
}

/// Строка без группировки — для подстановки в поля ввода.
String plainAmount(int minor) => formatMinor(minor).replaceAll('\u00A0', '');

/// Разбирает ввод пользователя («1234,56», «1234.5», «1234») в копейки.
/// Бросает FormatException, если сумма некорректна.
int parseMinor(String input) {
    final normalized =
        input.trim().replaceAll('\u00A0', '').replaceAll(' ', '');
    if (normalized.isEmpty) {
        throw const FormatException('Пустая сумма');
    }
    final parts = normalized.split(RegExp('[.,]'));
    if (parts.length > 2) {
        throw FormatException('Некорректная сумма: $input');
    }
    final rubles = int.tryParse(parts[0]);
    if (rubles == null || rubles < 0) {
        throw FormatException('Некорректная сумма: $input');
    }
    var cents = 0;
    if (parts.length == 2 && parts[1].isNotEmpty) {
        final fraction = parts[1];
        if (fraction.length > 2) {
            throw FormatException('Не более двух знаков после запятой');
        }
        final parsed = int.tryParse(fraction);
        if (parsed == null) {
            throw FormatException('Некорректная сумма: $input');
        }
        cents = fraction.length == 1 ? parsed * 10 : parsed;
    }
    return rubles * 100 + cents;
}
