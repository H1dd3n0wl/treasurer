import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../providers/repositories_providers.dart';
import '../providers/settings_provider.dart';
import '../providers/usecases_providers.dart';
import '../widgets/color_palette.dart';
import '../widgets/toast.dart';

const _uuid = Uuid();

/// Держит диалог над клавиатурой: нижний отступ = высота клавиатуры
/// (замечание владельца от 28.12: overflow при вводе в диалогах).
Widget _dialogAboveKeyboard(Widget dialog, BuildContext dialogContext) {
    return Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(dialogContext).bottom,
        ),
        child: dialog,
    );
}

/// Диалог допустимого минуса (PRD 5.5): 0 — минус недопустим.
Future<void> showThresholdDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final savedMessage = l10n.snackbarSaved;
    final amountErrorMessage = l10n.errorAmountInvalid;
    final current =
        await ref.read(settingsRepositoryProvider).getNegativeThresholdMinor();
    if (!context.mounted) return;

    final controller = TextEditingController(text: plainAmount(current));
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;
            return _dialogAboveKeyboard(
                AlertDialog(
                    title: Text(dialogL10n.thresholdDialogTitle),
                    content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Text(dialogL10n.thresholdDialogHint),
                            const SizedBox(height: 12),
                            TextField(
                                key: const Key('threshold-field'),
                                controller: controller,
                                autofocus: true,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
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
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: Text(dialogL10n.cancel),
                        ),
                        FilledButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: Text(dialogL10n.save),
                        ),
                    ],
                ),
                dialogContext,
            );
        },
    );

    if (confirmed != true) return;
    try {
        await ref.read(setNegativeThresholdProvider)(
            thresholdMinor: parseMinor(controller.text),
        );
        refreshAfterSettingsChange(ref);
        AppToast.show(savedMessage);
    } on FormatException {
        AppToast.show(amountErrorMessage, error: true);
    } on DomainException catch (error) {
        AppToast.show(error.message, error: true);
    }
}

/// Диалог счёта: создание обычного счёта с выбором цвета, правка имени/цвета
/// и удаление — ТОЛЬКО если по счёту нет ни одной операции (PRD 6.2,
/// уточнение владельца от 28.12). Имя уникально среди живых счетов
/// (замечание владельца от 28.12). Основной/буферный удалить нельзя.
Future<void> showAccountDialog(
    BuildContext context,
    WidgetRef ref, {
    Account? account,
}) async {
    final l10n = AppLocalizations.of(context)!;
    final savedMessage = l10n.snackbarSaved;
    final nameErrorMessage = l10n.errorNameEmpty;
    final nameExistsMessage = l10n.errorAccountNameExists;
    final hasOperationsErrorMessage = l10n.errorAccountHasOperations;
    final isCreating = account == null;

    // Счёт с операциями (даже удалёнными) не показывает кнопку удаления:
    // удаление сломало бы внешние ключи и историю.
    var hasOperations = false;
    if (!isCreating) {
        hasOperations = await ref
            .read(transactionsRepositoryProvider)
            .hasAnyForAccount(account.id);
        if (!context.mounted) return;
    }

    final controller = TextEditingController(text: account?.name ?? '');
    var color = account?.color ?? appPaletteColors.first;

    final action = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;
            return StatefulBuilder(
                builder: (dialogContext, setDialogState) {
                    return _dialogAboveKeyboard(
                        AlertDialog(
                            title: Text(dialogL10n.accountTitle),
                            content: SingleChildScrollView(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                        TextField(
                                            controller: controller,
                                            autofocus: true,
                                            decoration: InputDecoration(
                                                labelText: dialogL10n
                                                    .accountNameLabel,
                                                border:
                                                    const OutlineInputBorder(),
                                            ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(dialogL10n.categoryColorLabel),
                                        const SizedBox(height: 8),
                                        ColorPalettePicker(
                                            selectedColor: color,
                                            onChanged: (value) =>
                                                setDialogState(
                                                    () => color = value,
                                                ),
                                        ),
                                    ],
                                ),
                            ),
                            actions: [
                                if (!isCreating &&
                                    account.kind == AccountKind.regular &&
                                    !hasOperations)
                                    TextButton(
                                        onPressed: () => Navigator.of(
                                            dialogContext,
                                        ).pop('delete'),
                                        child: Text(
                                            dialogL10n.delete,
                                            style: TextStyle(
                                                color: Theme.of(dialogContext)
                                                    .colorScheme
                                                    .error,
                                            ),
                                        ),
                                    ),
                                TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(null),
                                    child: Text(dialogL10n.cancel),
                                ),
                                FilledButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop('save'),
                                    child: Text(dialogL10n.save),
                                ),
                            ],
                        ),
                        dialogContext,
                    );
                },
            );
        },
    );

    if (action == null) return;
    final name = controller.text.trim();
    if (name.isEmpty) {
        AppToast.show(nameErrorMessage, error: true);
        return;
    }

    // Уникальность имени среди живых счетов (без учёта регистра);
    // при правке сам счёт исключается из проверки.
    final liveAccounts =
        await ref.read(accountsRepositoryProvider).getAllLive();
    final duplicate = liveAccounts.any(
        (a) =>
            a.id != (account?.id ?? '') &&
            a.name.trim().toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
        AppToast.show(nameExistsMessage, error: true);
        return;
    }

    try {
        final repository = ref.read(accountsRepositoryProvider);
        if (isCreating) {
            await repository.add(Account(
                id: _uuid.v4(),
                name: name,
                kind: AccountKind.regular,
                icon: 'payments',
                color: color,
                isArchived: false,
                sortOrder: 100,
                createdAtMs: DateTime.now().millisecondsSinceEpoch,
            ));
        } else if (action == 'save') {
            await repository.update(Account(
                id: account.id,
                name: name,
                kind: account.kind,
                icon: account.icon,
                color: color,
                initialBalanceMinor: account.initialBalanceMinor,
                isArchived: account.isArchived,
                sortOrder: account.sortOrder,
                createdAtMs: account.createdAtMs,
            ));
        } else {
            // Страховка: операция могла появиться, пока открыт диалог.
            if (await ref
                .read(transactionsRepositoryProvider)
                .hasAnyForAccount(account.id)) {
                AppToast.show(hasOperationsErrorMessage, error: true);
                return;
            }
            await repository.softDelete(account.id, at: DateTime.now());
        }
        refreshAfterSettingsChange(ref);
        AppToast.show(savedMessage);
    } on DomainException catch (error) {
        AppToast.show(error.message, error: true);
    }
}

/// Диалог категории: добавление с типом И ЦВЕТОМ от вызывающей кнопки,
/// правка и удаление (мягкое; встроенные — только скрытие) — PRD 6.3.
Future<void> showCategoryDialog(
    BuildContext context,
    WidgetRef ref, {
    Category? category,

    /// Тип новой категории при создании (решение владельца от 28.12:
    /// две кнопки вместо выбора вида в диалоге).
    CategoryKind? createKind,
}) async {
    final l10n = AppLocalizations.of(context)!;
    final savedMessage = l10n.snackbarSaved;
    final nameErrorMessage = l10n.errorNameEmpty;
    final isCreating = category == null;

    final controller = TextEditingController(text: category?.name ?? '');
    final kind = category?.kind ?? createKind ?? CategoryKind.expense;
    var color = category?.color ?? appPaletteColors.first;
    var hidden = category?.isHidden ?? false;

    final action = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;
            return StatefulBuilder(
                builder: (dialogContext, setDialogState) {
                    return _dialogAboveKeyboard(
                        AlertDialog(
                            title: Text(dialogL10n.categoryTitle),
                            content: SingleChildScrollView(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                        TextField(
                                            controller: controller,
                                            autofocus: true,
                                            decoration: InputDecoration(
                                                labelText: dialogL10n
                                                    .categoryNameLabel,
                                                border:
                                                    const OutlineInputBorder(),
                                            ),
                                        ),
                                        const SizedBox(height: 12),
                                        // Свои: кнопка удаления; встроенные:
                                        // скрытие вместо удаления.
                                        if (!isCreating &&
                                            category.isBuiltIn)
                                            SwitchListTile(
                                                contentPadding: EdgeInsets.zero,
                                                title: Text(dialogL10n
                                                    .categoryHiddenMark),
                                                value: hidden,
                                                onChanged: (value) =>
                                                    setDialogState(
                                                        () => hidden = value,
                                                    ),
                                            )
                                        else if (!isCreating)
                                            TextButton(
                                                onPressed: () => Navigator.of(
                                                    dialogContext,
                                                ).pop('delete'),
                                                child: Text(
                                                    dialogL10n.delete,
                                                    style: TextStyle(
                                                        color: Theme.of(
                                                            dialogContext,
                                                        ).colorScheme.error,
                                                    ),
                                                ),
                                            ),
                                        const SizedBox(height: 12),
                                        Text(dialogL10n.categoryColorLabel),
                                        const SizedBox(height: 8),
                                        ColorPalettePicker(
                                            selectedColor: color,
                                            onChanged: (value) =>
                                                setDialogState(
                                                    () => color = value,
                                                ),
                                        ),
                                    ],
                                ),
                            ),
                            actions: [
                                TextButton(
                                    onPressed: () => Navigator.of(
                                        dialogContext,
                                    ).pop(null),
                                    child: Text(dialogL10n.cancel),
                                ),
                                FilledButton(
                                    onPressed: () => Navigator.of(
                                        dialogContext,
                                    ).pop('save'),
                                    child: Text(dialogL10n.save),
                                ),
                            ],
                        ),
                        dialogContext,
                    );
                },
            );
        },
    );

    if (action == null) return;
    final name = controller.text.trim();
    if (name.isEmpty) {
        AppToast.show(nameErrorMessage, error: true);
        return;
    }

    try {
        if (action == 'save') {
            await ref.read(saveCategoryProvider)(
                name: name,
                kind: kind,
                color: color,
                existingId: isCreating ? null : category.id,
                hidden: isCreating ? null : hidden,
            );
        } else {
            // DeleteCategory сам выбирает способ: с операциями — мягкое,
            // без операций — полное удаление строки (PRD 6.3).
            await ref.read(deleteCategoryProvider)(category!.id);
        }
        refreshAfterSettingsChange(ref);
        AppToast.show(savedMessage);
    } on DomainException catch (error) {
        AppToast.show(error.message, error: true);
    }
}
