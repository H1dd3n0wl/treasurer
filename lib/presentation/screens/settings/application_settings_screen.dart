
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/core/utils/money.dart';
import 'package:treasurer/l10n/generated/app_localizations.dart';

import '../../providers/repositories_providers.dart';
import '../../providers/settings_provider.dart';
import '../../quick_add/set_rate_dialog.dart';
import '../../settings/settings_dialogs.dart';
import '../../widgets/toast.dart';

/// Подэкран «Настройки приложения»: дневная норма, допустимый минус,
/// уведомления (PRD 7.6). Язык и тема — в будущих версиях.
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
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                            Text(l10n.dashboardLoadError),
                            const SizedBox(height: 8),
                            FilledButton(
                                onPressed: () =>
                                    ref.invalidate(settingsDataProvider),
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
                                    ListTile(
                                        title: Text(l10n.settingsDailyNorm),
                                        trailing: data.currentRate == null
                                            ? null
                                            : Text(
                                                '+${formatMinor(data.currentRate!.rateMinor)}',
                                            ),
                                        onTap: () => showSetRateDialog(
                                            context,
                                            ref,
                                            currentRateMinor:
                                                data.currentRate?.rateMinor,
                                        ),
                                    ),
                                    ListTile(
                                        title: Text(l10n.settingsThreshold),
                                        trailing: Text(
                                            data.thresholdMinor == 0
                                                ? l10n.budgetNoMinusAllowed
                                                : formatMinor(
                                                    -data.thresholdMinor,
                                                ),
                                        ),
                                        onTap: () =>
                                            showThresholdDialog(context, ref),
                                    ),
                                    SwitchListTile(
                                        title: Text(l10n.settingsNotifications),
                                        value: data.notificationsEnabled,
                                        onChanged: (value) async {
                                            await ref
                                                .read(settingsRepositoryProvider)
                                                .setNotificationsEnabled(value);
                                            refreshAfterSettingsChange(ref);
                                            AppToast.show(
                                                l10n.snackbarSaved,
                                            );
                                        },
                                    ),
                                ],
                            ),
                        ),
                        Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                                l10n.thresholdDialogHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                ),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}
