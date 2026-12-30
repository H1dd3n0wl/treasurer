import 'package:treasurer/domain/repositories/balance_repository.dart';
import 'package:treasurer/domain/usecases/save_transfer.dart';

/// «Закрыть минус из буфера» (PRD 5.4, SPEC 5): перевод всего остатка
/// буферного счёта на основной — выполняется вручную по решению
/// пользователя, когда локальный баланс ушёл в минус.
class CloseMinusFromBuffer {
    CloseMinusFromBuffer({
        required BalanceRepository balanceRepository,
        required SaveTransfer saveTransfer,
    })  : _balance = balanceRepository,
          _transfer = saveTransfer;

    final BalanceRepository _balance;
    final SaveTransfer _transfer;

    /// Переводит весь остаток буфера на основной счёт; возвращает
    /// переведённую сумму (0 — буфер пуст, перевода не было).
    /// Сумма берётся из свежего среза балансов на момент вызова.
    Future<int> call() async {
        final snapshot = await _balance.snapshot();
        final bufferBalance = snapshot.balanceOf(snapshot.bufferAccountId);
        if (bufferBalance <= 0) return 0;
        await _transfer(
            amountMinor: bufferBalance,
            fromAccountId: snapshot.bufferAccountId,
            toAccountId: snapshot.mainAccountId,
        );
        return bufferBalance;
    }
}
