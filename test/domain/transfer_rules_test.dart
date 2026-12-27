import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/rules/transfer_rules.dart';

/// Тесты матрицы разрешённых переводов (PRD 5.4, SPEC 3.4).
/// Правило владельца от 28.12: переводы ИЗ основного запрещены полностью.
void main() {
    test('буфер → основной разрешён', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.buffer,
                toKind: AccountKind.main,
                fromId: 'b',
                toId: 'm',
            ),
            isTrue,
        );
    });

    test('буфер ↔ обычный разрешён в обе стороны', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.buffer,
                toKind: AccountKind.regular,
                fromId: 'b',
                toId: 'r1',
            ),
            isTrue,
        );
        expect(
            isTransferAllowed(
                fromKind: AccountKind.regular,
                toKind: AccountKind.buffer,
                fromId: 'r1',
                toId: 'b',
            ),
            isTrue,
        );
    });

    test('обычный ↔ обычный разрешён (разные счета)', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.regular,
                toKind: AccountKind.regular,
                fromId: 'r1',
                toId: 'r2',
            ),
            isTrue,
        );
    });

    test('переводы ИЗ основного запрещены (в любую цель)', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.main,
                toKind: AccountKind.regular,
                fromId: 'm',
                toId: 'r1',
            ),
            isFalse,
        );
        expect(
            isTransferAllowed(
                fromKind: AccountKind.main,
                toKind: AccountKind.buffer,
                fromId: 'm',
                toId: 'b',
            ),
            isFalse,
        );
    });

    test('перевод на основной разрешён (закрытие минуса)', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.regular,
                toKind: AccountKind.main,
                fromId: 'r1',
                toId: 'm',
            ),
            isTrue,
        );
    });

    test('перевод «сам в себя» запрещён', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.regular,
                toKind: AccountKind.regular,
                fromId: 'r1',
                toId: 'r1',
            ),
            isFalse,
        );
        expect(
            isTransferAllowed(
                fromKind: AccountKind.buffer,
                toKind: AccountKind.buffer,
                fromId: 'b',
                toId: 'b',
            ),
            isFalse,
        );
    });
}
