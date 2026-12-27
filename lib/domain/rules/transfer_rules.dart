import '../entities/account.dart';

/// Правила переводов (PRD 5.4, SPEC 3.4):
/// - разрешены: буфер↔основной, обычный↔обычный, буфер↔обычный;
/// - запрещены: основной↔обычный (смешение моделей) и перевод «сам в себя».
///
/// Идентичность счетов проверяем по id, если он передан; иначе — только
/// по видам счетов.
bool isTransferAllowed({
    required AccountKind fromKind,
    required AccountKind toKind,
    String? fromId,
    String? toId,
}) {
    if (fromId != null && toId != null && fromId == toId) return false;

    final involvesMain =
        fromKind == AccountKind.main || toKind == AccountKind.main;
    final involvesRegular =
        fromKind == AccountKind.regular || toKind == AccountKind.regular;
    if (involvesMain && involvesRegular) return false;

    return true;
}
