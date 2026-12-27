import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/rules/transfer_rules.dart';

/// Тесты матрицы разрешённых переводов (PRD 5.4, SPEC 3.4).
void main() {
    test('буфер↔основной разрешён в обе стороны', () {
        expect(
            isTransferAllowed(
                fromKind: AccountKind.buffer,
                toKind: AccountKind.main,
                fromId: 'b',
                toId: 'm',
            ),
            isTrue,
        );
        expect(
            isTransferAllowed(
                fromKind: AccountKind.main,
                toKind: AccountKind.buffer,
                fromId: 'm',
                toId: 'b',
            ),
            isTrue,
        );
    });

    test('буфер↔обычный разрешён', () {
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

    test('обычный↔обычный разрешён (разные счета)', () {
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

    test('основной↔обычный запрещён в обе стороны', () {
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
                fromKind: AccountKind.regular,
                toKind: AccountKind.main,
                fromId: 'r1',
                toId: 'm',
            ),
            isFalse,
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
                fromKind: AccountKind.main,
                toKind: AccountKind.main,
                fromId: 'm',
                toId: 'm',
            ),
            isFalse,
        );
    });
}
