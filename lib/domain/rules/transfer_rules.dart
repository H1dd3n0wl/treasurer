import 'package:treasurer/domain/entities/account.dart';

/// Правила переводов (PRD 5.4, SPEC 3.4):
/// - переводы ИЗ основного счёта запрещены полностью (замечание владельца
///   от 28.12: основной счёт — только получатель);
/// - разрешены: буфер → основной, буфер ↔ обычный, обычный ↔ обычный;
/// - перевод «сам в себя» запрещён.
bool isTransferAllowed({
    required AccountKind fromKind,
    required AccountKind toKind,
    String? fromId,
    String? toId,
}) {
    if (fromId != null && toId != null && fromId == toId) return false;
    if (fromKind == AccountKind.main) return false;
    return true;
}
