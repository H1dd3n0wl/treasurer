import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:treasurer/core/errors/domain_exception.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/domain/entities/app_theme_mode.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/providers/repositories_providers.dart';
import 'package:treasurer/presentation/providers/settings_provider.dart';
import 'package:treasurer/presentation/providers/theme_mode_provider.dart';
import 'package:treasurer/presentation/providers/usecases_providers.dart';
import 'package:treasurer/presentation/quick_add/set_rate_dialog.dart';
import 'package:treasurer/presentation/settings/settings_dialogs.dart';
import 'package:treasurer/presentation/widgets/toast.dart';

/// Подэкран «Настройки приложения»: тема, дневная норма, допустимый
/// минус, уведомления, экспорт и бэкап (PRD 7.6, SPEC 8). Язык — в
/// будущих версиях.
class ApplicationSettingsScreen extends ConsumerWidget {
    const ApplicationSettingsScreen({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final settings = ref.watch(settingsDataProvider);

        return Scaffold(
            appBar: AppBar(title: Text(l10n.settingsAppSection)),
            body: settings.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            Text(l10n.dashboardLoadError),
                            const SizedBox(height: 8),
                            FilledButton(
                                onPressed: () => ref.invalidate(settingsDataProvider),
                                child: Text(l10n.retry),
                            ),
                        ],
                    ),
                ),
                data: (data) => ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                        Card(
                            child: Column(
                                children: [
                                    _sectionTitle(context, l10n.settingsNormSection),
                                    ListTile(
                                        title: Text(l10n.settingsDailyNorm),
                                        trailing: data.currentRate == null
                                                ? null
                                                : Text('+${formatMinor(data.currentRate!.rateMinor)}'),
                                        onTap: () => showSetRateDialog(
                                            context,
                                            ref,
                                            currentRateMinor: data.currentRate?.rateMinor,
                                        ),
                                    ),
                                    ListTile(
                                        title: Text(l10n.settingsThreshold),
                                        trailing: Text(
                                            data.thresholdMinor == 0
                                                    ? l10n.budgetNoMinusAllowed
                                                    : formatMinor(-data.thresholdMinor),
                                        ),
                                        onTap: () => showThresholdDialog(context, ref),
                                    ),
                                    ListTile(
                                        title: Text(l10n.settingsAccrualStart),
                                        trailing: Text(
                                            data.accrualStartDate == null
                                                    ? '—'
                                                    : formatDate(data.accrualStartDate!),
                                            style: theme.textTheme.bodyLarge,
                                        ),
                                        onTap: () async {
                                            final picked = await showDatePicker(
                                                context: context,
                                                initialDate: data.accrualStartDate ?? DateTime.now(),
                                                firstDate: kFirstSelectableDate,
                                                lastDate: DateTime.now(),
                                            );
                                            if (picked == null) return;
                                            await ref
                                                    .read(settingsRepositoryProvider)
                                                    .setAccrualStartDate(picked);
                                            // Пересобираем начисления СРАЗУ
                                            // (решение владельца от 29.12):
                                            // история и дашборд отражают
                                            // новую дату без ожидания.
                                            await ref.read(runDailyAccrualsProvider)();
                                            refreshAfterSettingsChange(ref);
                                            if (context.mounted) {
                                                AppToast.show(l10n.snackbarSaved);
                                            }
                                        },
                                    ),
                                    SwitchListTile(
                                        title: Text(l10n.settingsNotifications),
                                        value: data.notificationsEnabled,
                                        onChanged: (value) async {
                                            await ref
                                                    .read(settingsRepositoryProvider)
                                                    .setNotificationsEnabled(value);
                                            refreshAfterSettingsChange(ref);
                                            AppToast.show(l10n.snackbarSaved);
                                        },
                                    ),
                                ],
                            ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                            child: Column(
                                children: [
                                    _sectionTitle(context, l10n.settingsTheme),
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                                        child: SegmentedButton<AppThemeMode>(
                                            segments: [
                                                ButtonSegment(
                                                    value: AppThemeMode.dark,
                                                    label: Text(l10n.themeDark),
                                                ),
                                                ButtonSegment(
                                                    value: AppThemeMode.light,
                                                    label: Text(l10n.themeLight),
                                                ),
                                            ],
                                            selected: {
                                                ref.watch(themeModeProvider) == AppThemeMode.light
                                                        ? AppThemeMode.light
                                                        : AppThemeMode.dark,
                                            },
                                            onSelectionChanged: (selection) async {
                                                await ref
                                                        .read(themeModeProvider.notifier)
                                                        .set(selection.first);
                                            },
                                        ),
                                    ),
                                ],
                            ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                            child: Column(
                                children: [
                                    _sectionTitle(context, l10n.exportBackupSection),
                                    ListTile(
                                        leading: const Icon(Icons.table_view),
                                        title: Text(l10n.exportCsvTile),
                                        onTap: () => _exportCsv(context, ref),
                                    ),
                                    ListTile(
                                        leading: const Icon(Icons.save),
                                        title: Text(l10n.createBackupTile),
                                        onTap: () => _createBackup(context, ref),
                                    ),
                                    ListTile(
                                        leading: const Icon(Icons.restore),
                                        title: Text(l10n.restoreBackupTile),
                                        onTap: () => _restoreBackup(context, ref),
                                    ),
                                    ListTile(
                                        leading: Icon(
                                            Icons.restart_alt,
                                            color: theme.colorScheme.error,
                                        ),
                                        title: Text(
                                            l10n.settingsFullReset,
                                            style: theme.textTheme.bodyLarge?.copyWith(
                                                color: theme.colorScheme.error,
                                            ),
                                        ),
                                        subtitle: Text(
                                            l10n.settingsFullResetHint,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall?.copyWith(
                                                color: theme.colorScheme.onSurfaceVariant,
                                            ),
                                        ),
                                        onTap: () => _resetAll(context, ref),
                                    ),
                                    Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                        child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                                l10n.exportHint,
                                                style: theme.textTheme.bodySmall?.copyWith(
                                                    color: theme.colorScheme.onSurfaceVariant,
                                                ),
                                            ),
                                        ),
                                    ),
                                ],
                            ),
                        ),
                    ],
                ),
            ),
        );
    }

    Widget _sectionTitle(BuildContext context, String text) {
        return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(text, style: Theme.of(context).textTheme.titleMedium),
            ),
        );
    }

    /// Диалог с путём готового файла и копированием в буфер обмена.
    Future<void> _showPathDialog(
        BuildContext context,
        String title,
        String path,
    ) async {
        final l10n = AppLocalizations.of(context)!;
        final copyMessage = l10n.pathCopied;

        await showDialog<void>(
            context: context,
            builder: (dialogContext) {
                final dialogL10n = AppLocalizations.of(dialogContext)!;
                return AlertDialog(
                    title: Text(title),
                    content: SelectableText(path),
                    actions: [
                        TextButton(
                            onPressed: () {
                                Clipboard.setData(ClipboardData(text: path));
                                Navigator.of(dialogContext).pop();
                                AppToast.show(copyMessage);
                            },
                            child: Text(dialogL10n.copyPath),
                        ),
                        TextButton(
                            onPressed: () async {
                                // Системное меню «Поделиться»: файл можно
                                // сохранить в Загрузки/Telegram и т.п.
                                try {
                                    await SharePlus.instance.share(
                                        ShareParams(files: [XFile(path)], text: title),
                                    );
                                } catch (_) {}
                            },
                            child: Text(dialogL10n.shareFile),
                        ),
                        FilledButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            child: Text(dialogL10n.done),
                        ),
                    ],
                );
            },
        );
    }

    Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
        final l10n = AppLocalizations.of(context)!;
        final readyTitle = l10n.exportReadyTitle;
        try {
            final path = await ref.read(exportCsvProvider)();
            if (!context.mounted) return;
            await _showPathDialog(context, readyTitle, path);
        } on Exception catch (error) {
            if (context.mounted) {
                AppToast.show('$readyTitle: $error', error: true);
            }
        }
    }

    Future<void> _createBackup(BuildContext context, WidgetRef ref) async {
        final l10n = AppLocalizations.of(context)!;
        final readyTitle = l10n.backupReadyTitle;
        try {
            final path = await ref.read(backupJsonProvider)();
            if (!context.mounted) return;
            await _showPathDialog(context, readyTitle, path);
        } on Exception catch (error) {
            if (context.mounted) {
                AppToast.show('$readyTitle: $error', error: true);
            }
        }
    }

    /// Полный сброс: подтверждение → транзакционный сброс к сиду →
    /// инвалидация всех зависимых провайдеров (решение владельца
    /// от 29.12).
    Future<void> _resetAll(BuildContext context, WidgetRef ref) async {
        final l10n = AppLocalizations.of(context)!;
        final doneMessage = l10n.resetDone;

        final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
                final dialogL10n = AppLocalizations.of(dialogContext)!;
                final dialogTheme = Theme.of(dialogContext);
                return AlertDialog(
                    title: Text(dialogL10n.resetConfirmTitle),
                    content: Text(dialogL10n.resetConfirmInfo),
                    actions: [
                        TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(false),
                            child: Text(dialogL10n.cancel),
                        ),
                        FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: dialogTheme.colorScheme.error,
                                foregroundColor: dialogTheme.colorScheme.onError,
                            ),
                            onPressed: () => Navigator.of(dialogContext).pop(true),
                            child: Text(dialogL10n.resetConfirmButton),
                        ),
                    ],
                );
            },
        );
        if (confirmed != true) return;

        try {
            await ref.read(resetAllDataProvider)();
            refreshAfterSettingsChange(ref);
            if (context.mounted) {
                AppToast.show(doneMessage);
            }
        } on Exception catch (error) {
            AppToast.show(error.toString(), error: true);
        }
    }

    Future<void> _restoreBackup(BuildContext context, WidgetRef ref) async {
        final l10n = AppLocalizations.of(context)!;
        final restoreMessage = l10n.restoreDone;
        final restoreErrorMessage = l10n.restoreError;

        final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
                final dialogL10n = AppLocalizations.of(dialogContext)!;
                return AlertDialog(
                    title: Text(dialogL10n.restoreConfirmTitle),
                    content: Text(dialogL10n.restoreConfirmInfo),
                    actions: [
                        TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(false),
                            child: Text(dialogL10n.cancel),
                        ),
                        FilledButton(
                            onPressed: () => Navigator.of(dialogContext).pop(true),
                            child: Text(dialogL10n.restoreBackupTile),
                        ),
                    ],
                );
            },
        );
        if (confirmed != true || !context.mounted) return;

        final result = await FilePicker.pickFiles(
            type: FileType.custom,
            allowedExtensions: ['json'],
        );
        final path = result.firstOrNull?.path;
        if (path == null || !context.mounted) return;

        try {
            await ref.read(restoreJsonProvider)(path);
            refreshAfterSettingsChange(ref);
            AppToast.show(restoreMessage);
        } on DomainException catch (error) {
            AppToast.show(error.message, error: true);
        } on FileSystemException {
            AppToast.show(restoreErrorMessage, error: true);
        }
    }
}
