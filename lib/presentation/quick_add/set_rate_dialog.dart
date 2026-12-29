import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/dashboard_provider.dart';
import 'package:treasurer/presentation/providers/history_provider.dart';
import 'package:treasurer/presentation/providers/settings_provider.dart';
import 'package:treasurer/presentation/providers/usecases_providers.dart';
import 'package:treasurer/presentation/widgets/toast.dart';

/// Диалог установки дневной нормы (PRD 7.4, 7.6).
/// Новая норма действует с сегодняшнего дня, история сохраняется.
Future<void> showSetRateDialog(
    BuildContext context,
    WidgetRef ref, {
    int? currentRateMinor,
}) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(
        text: currentRateMinor == null ? '' : plainAmount(currentRateMinor),
    );
    final savedMessage = l10n.snackbarSaved;
    final amountErrorMessage = l10n.errorAmountInvalid;

    final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;
            return AlertDialog(
                title: Text(dialogL10n.setRateTitle),
                content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(dialogL10n.setRateHint),
                        const SizedBox(height: 12),
                        TextField(
                            key: const Key('set-rate-field'),
                            controller: controller,
                            autofocus: true,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                            ),
                            inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                ),
                            ],
                            decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                            ),
                        ),
                    ],
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text(dialogL10n.cancel),
                    ),
                    FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(dialogL10n.setRateSave),
                    ),
                ],
            );
        },
    );

    if (result != true) return;
    try {
        final rateMinor = parseMinor(controller.text);
        await ref.read(setDailyRateProvider)(rateMinor: rateMinor);
        // Норма влияет на всю историю начислений с даты начала —
        // пересобираем сразу и обновляем журнал (решение владельца
        // от 29.12).
        await ref.read(runDailyAccrualsProvider)();
        ref.invalidate(dashboardProvider);
        ref.invalidate(operationsProvider);
        ref.invalidate(settingsDataProvider);
        AppToast.show(savedMessage);
    } on FormatException {
        AppToast.show(amountErrorMessage, error: true);
    } on DomainException catch (error) {
        AppToast.show(error.message, error: true);
    }
}
