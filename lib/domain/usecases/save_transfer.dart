import 'package:uuid/uuid.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/domain/repositories/accounts_repository.dart';
import 'package:treasurer/domain/repositories/transactions_repository.dart';
import 'package:treasurer/domain/rules/sufficient_funds.dart';
import 'package:treasurer/domain/rules/transfer_rules.dart';

/// Сохранение перевода между счетами (PRD 5.4, SPEC 3.4). Дата не может
/// быть в будущем. Переводы из основного счёта запрещены; сальдо счёта-
/// источника (не основного) не может уходить в минус.
///
/// Разрешены: буфер↔основной, обычный↔обычный, буфер↔обычный.
/// Запрещены: основной↔обычный и перевод «сам в себя».
class SaveTransfer {
    SaveTransfer({
        required TransactionsRepository transactionsRepository,
        required AccountsRepository accountsRepository,
    })  : _transactions = transactionsRepository,
          _accounts = accountsRepository;

    final TransactionsRepository _transactions;
    final AccountsRepository _accounts;

    static const _uuid = Uuid();

    Future<void> call({
        required int amountMinor,
        required String fromAccountId,
        required String toAccountId,
        int? amountToMinor,
        DateTime? date,
        String? note,
    }) async {
        if (amountMinor <= 0) {
            throw const DomainException('Сумма перевода должна быть больше нуля');
        }
        final effectiveDate = date ?? DateTime.now();
        if (isFutureLocalDate(effectiveDate)) {
            throw const DomainException('Дата не может быть в будущем');
        }
        final from = await _accounts.getById(fromAccountId);
        if (from == null) {
            throw const DomainException('Счёт списания не найден');
        }
        if (!from.isLive) {
            throw const DomainException('Счёт списания удалён');
        }
        final to = await _accounts.getById(toAccountId);
        if (to == null) {
            throw const DomainException('Счёт зачисления не найден');
        }
        if (!to.isLive) {
            throw const DomainException('Счёт зачисления удалён');
        }
        if (!isTransferAllowed(
            fromKind: from.kind,
            toKind: to.kind,
            fromId: from.id,
            toId: to.id,
        )) {
            throw const DomainException(
                'Такой перевод запрещён (основной ↔ обычный счёт)',
            );
        }
        await ensureSufficientFunds(
            accountsRepository: _accounts,
            transactionsRepository: _transactions,
            account: from,
            amountMinor: amountMinor,
        );
        await _transactions.add(TxOperation(
            id: _uuid.v4(),
            type: OperationType.transfer,
            amountMinor: amountMinor,
            accountId: from.id,
            accountToId: to.id,
            amountToMinor: amountToMinor,
            dateMs: effectiveDate.millisecondsSinceEpoch,
            note: note,
        ));
    }
}
