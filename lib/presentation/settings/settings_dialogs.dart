import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/account.dart';
import 'package:treasurer/domain/entities/category.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../providers/settings_provider.dart';
import '../providers/usecases_providers.dart';
import '../providers/repositories_providers.dart';

const _uuid = Uuid();

/// Диалог допустимого минуса (PRD 5.5): 0 — минус недопустим.
Future<void> showThresholdDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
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
            return AlertDialog(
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
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text(dialogL10n.cancel),
                    ),
                    FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(dialogL10n.save),
                    ),
                ],
            );
        },
    );

    if (confirmed != true) return;
    try {
        await ref.read(setNegativeThresholdProvider)(
            thresholdMinor: parseMinor(controller.text),
        );
        refreshAfterSettingsChange(ref);
        messenger.showSnackBar(SnackBar(content: Text(savedMessage)));
    } on FormatException {
        messenger.showSnackBar(SnackBar(content: Text(amountErrorMessage)));
    } on DomainException catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
}

/// Диалог счёта: создание обычного счёта либо переименование/архивация.
Future<void> showAccountDialog(
    BuildContext context,
    WidgetRef ref, {
    Account? account,
}) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final savedMessage = l10n.snackbarSaved;
    final nameErrorMessage = l10n.errorNameEmpty;
    final isCreating = account == null;

    final controller = TextEditingController(text: account?.name ?? '');
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;
            return AlertDialog(
                title: Text(dialogL10n.accountTitle),
                content: TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: InputDecoration(
                        labelText: dialogL10n.accountNameLabel,
                        border: const OutlineInputBorder(),
                    ),
                ),
                actions: [
                    if (!isCreating && account.kind == AccountKind.regular)
                        TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: Text(dialogL10n.delete),
                        ),
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(null),
                        child: Text(dialogL10n.cancel),
                    ),
                    FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(dialogL10n.save),
                    ),
                ],
            );
        },
    );

    if (confirmed == null) return;
    final name = controller.text.trim();
    if (name.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(nameErrorMessage)));
        return;
    }

    try {
        if (isCreating) {
            await ref.read(accountsRepositoryProvider).add(Account(
                id: _uuid.v4(),
                name: name,
                kind: AccountKind.regular,
                icon: 'payments',
                color: 0xFF90A4AE,
                isArchived: false,
                sortOrder: 100,
                createdAtMs: DateTime.now().millisecondsSinceEpoch,
            ));
        } else if (confirmed) {
            // Переименование (только поля имени, остальное сохраняем).
            await ref.read(accountsRepositoryProvider).update(Account(
                id: account.id,
                name: name,
                kind: account.kind,
                icon: account.icon,
                color: account.color,
                initialBalanceMinor: account.initialBalanceMinor,
                isArchived: account.isArchived,
                sortOrder: account.sortOrder,
                createdAtMs: account.createdAtMs,
            ));
        } else {
            // Архивация обычного счёта (кнопка «Удалить» в диалоге).
            await ref
                .read(accountsRepositoryProvider)
                .update(Account(
                    id: account.id,
                    name: account.name,
                    kind: account.kind,
                    icon: account.icon,
                    color: account.color,
                    initialBalanceMinor: account.initialBalanceMinor,
                    isArchived: true,
                    sortOrder: account.sortOrder,
                    createdAtMs: account.createdAtMs,
                ));
        }
        refreshAfterSettingsChange(ref);
        messenger.showSnackBar(SnackBar(content: Text(savedMessage)));
    } on DomainException catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
}

/// Диалог категории: добавление (с выбором типа) либо правка/скрытие.
Future<void> showCategoryDialog(
    BuildContext context,
    WidgetRef ref, {
    Category? category,
}) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final savedMessage = l10n.snackbarSaved;
    final nameErrorMessage = l10n.errorNameEmpty;
    final isCreating = category == null;

    final controller = TextEditingController(text: category?.name ?? '');
    CategoryKind kind = category?.kind ?? CategoryKind.expense;
    var hidden = category?.isHidden ?? false;

    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;
            return StatefulBuilder(
                builder: (dialogContext, setDialogState) => AlertDialog(
                    title: Text(dialogL10n.categoryTitle),
                    content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            TextField(
                                controller: controller,
                                autofocus: true,
                                decoration: InputDecoration(
                                    labelText: dialogL10n.categoryNameLabel,
                                    border: const OutlineInputBorder(),
                                ),
                            ),
                            const SizedBox(height: 12),
                            if (isCreating)
                                SegmentedButton<CategoryKind>(
                                    segments: [
                                        ButtonSegment(
                                            value: CategoryKind.expense,
                                            label:
                                                Text(dialogL10n.categoryKindExpense),
                                        ),
                                        ButtonSegment(
                                            value: CategoryKind.income,
                                            label:
                                                Text(dialogL10n.categoryKindIncome),
                                        ),
                                    ],
                                    selected: {kind},
                                    onSelectionChanged: (selection) =>
                                        setDialogState(() => kind = selection.first),
                                )
                            else
                                SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(dialogL10n.categoryHiddenMark),
                                    value: hidden,
                                    onChanged: (value) =>
                                        setDialogState(() => hidden = value),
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
                            onPressed: () => Navigator.of(dialogContext).pop(true),
                            child: Text(dialogL10n.save),
                        ),
                    ],
                ),
            );
        },
    );

    if (confirmed != true) return;
    final name = controller.text.trim();
    if (name.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(nameErrorMessage)));
        return;
    }

    try {
        final repository = ref.read(categoriesRepositoryProvider);
        if (isCreating) {
            await repository.add(Category(
                id: _uuid.v4(),
                name: name,
                kind: kind,
                icon: 'label',
                color: 0xFF90A4AE,
                isBuiltIn: false,
                isHidden: false,
                sortOrder: 100,
            ));
        } else {
            await repository.update(Category(
                id: category.id,
                name: name,
                kind: category.kind,
                icon: category.icon,
                color: category.color,
                isBuiltIn: category.isBuiltIn,
                isHidden: hidden,
                sortOrder: category.sortOrder,
            ));
        }
        refreshAfterSettingsChange(ref);
        messenger.showSnackBar(SnackBar(content: Text(savedMessage)));
    } on DomainException catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
}
