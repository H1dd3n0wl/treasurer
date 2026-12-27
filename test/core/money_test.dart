import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/utils/money.dart';

/// Тесты формата денег: копейки ↔ строка «1 234,56».
void main() {
    group('formatMinor', () {
        test('обычная сумма с копейками', () {
            expect(formatMinor(123456), '1\u00A0234,56');
        });

        test('целые рубли', () {
            expect(formatMinor(70000), '700,00');
        });

        test('меньше рубля', () {
            expect(formatMinor(5), '0,05');
            expect(formatMinor(0), '0,00');
        });

        test('отрицательная сумма', () {
            expect(formatMinor(-500), '-5,00');
            expect(formatMinor(-123456), '-1\u00A0234,56');
        });

        test('большие числа с группировкой', () {
            expect(formatMinor(100000000), '1\u00A0000\u00A0000,00');
        });
    });

    group('plainAmount', () {
        test('без группировки — для подстановки в поле ввода', () {
            expect(plainAmount(123456), '1234,56');
            expect(plainAmount(70000), '700,00');
        });
    });

    group('parseMinor', () {
        test('разные форматы ввода', () {
            expect(parseMinor('1234,56'), 123456);
            expect(parseMinor('1234.5'), 123450);
            expect(parseMinor('1234'), 123400);
            expect(parseMinor('0,05'), 5);
            expect(parseMinor(' 1\u00A0234,56 '), 123456);
            expect(parseMinor('1 234,56'), 123456);
        });

        test('некорректный ввод отклоняется', () {
            expect(() => parseMinor(''), throwsFormatException);
            expect(() => parseMinor('abc'), throwsFormatException);
            expect(() => parseMinor('12,345'), throwsFormatException);
            expect(() => parseMinor('1.2.3'), throwsFormatException);
            expect(() => parseMinor(',5'), throwsFormatException);
        });
    });
}
