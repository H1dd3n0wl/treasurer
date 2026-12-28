import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/operation.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

/// Подзаголовок записи начисления (решение владельца от 29.12):
/// явный диапазон периода + дневная ставка, например
/// «28.12 – 03.01 · 300/день». Ставка показывается, когда сумма
/// делится на число дней поровну (внутри периода была одна норма);
/// для смешанного периода остаётся только диапазон.
String accrualSubtitle(AppLocalizations l10n, TxOperation op) {
    final first = DateTime.fromMillisecondsSinceEpoch(
        op.accrualDateMs ?? op.dateMs,
    );
    final last = DateTime.fromMillisecondsSinceEpoch(op.dateMs);
    final range = formatDayMonthRange(first, last);

    final days = last.difference(first).inDays + 1;
    if (days > 0 && op.amountMinor % days == 0) {
        final perDay = formatMinor(op.amountMinor ~/ days);
        return '$range · ${l10n.accrualPerDay(perDay)}';
    }
    return range;
}
