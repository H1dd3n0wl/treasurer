import 'package:flutter_test/flutter_test.dart';
import 'package:treasurer/core/utils/dates.dart';
import 'package:treasurer/domain/entities/balance_snapshot.dart';
import 'package:treasurer/domain/usecases/check_threshold_alert.dart';

import 'fake_repositories.dart';

/// Тесты проверки пересечения допустимого минуса (PRD 5.5, SPEC 4.3).
void main() {
    late FakeBalanceRepository balance;
    late FakeSettingsRepository settings;
    late FakeThresholdAlertSender sender;

    setUp(() {
        balance = FakeBalanceRepository(
            const BalanceSnapshot(
                localBalanceMinor: -40000,
                mainAccountId: 'm',
                bufferAccountId: 'b',
                accountBalancesMinor: {},
            ),
        );
        settings = FakeSettingsRepository();
        sender = FakeThresholdAlertSender();
    });

    CheckThresholdAlert build() => CheckThresholdAlert(
        balanceRepository: balance,
        settingsRepository: settings,
        alertSender: sender,
    );

    test('ниже порога → уведомление отправляется и день запоминается',
        () async {
        settings.negativeThresholdMinor = 30000;
        final today = localMidnight(DateTime.now());

        await build()();

        expect(sender.calls, 1);
        expect(sender.balances.single, -40000);
        expect(settings.lastNegativeAlertDay, today);
    });

    test('повторная проверка в тот же день не дублирует уведомление',
        () async {
        settings.negativeThresholdMinor = 30000;
        final usecase = build();

        await usecase();
        await usecase();

        expect(sender.calls, 1);
    });

    test('выше порога → тишина', () async {
        settings.negativeThresholdMinor = 30000;
        balance.snapshotValue = const BalanceSnapshot(
            localBalanceMinor: 100000,
            mainAccountId: 'm',
            bufferAccountId: 'b',
            accountBalancesMinor: {},
        );

        await build()();

        expect(sender.calls, 0);
    });

    test('порог 0: нулевой баланс не считается минусом', () async {
        settings.negativeThresholdMinor = 0;
        balance.snapshotValue = const BalanceSnapshot(
            localBalanceMinor: 0,
            mainAccountId: 'm',
            bufferAccountId: 'b',
            accountBalancesMinor: {},
        );

        await build()();

        expect(sender.calls, 0);
    });

    test('уведомления выключены → не отправляются', () async {
        settings.negativeThresholdMinor = 30000;
        settings.notificationsEnabled = false;

        await build()();

        expect(sender.calls, 0);
    });

    test('ошибка отправки не помечает день (повтор при следующей проверке)',
        () async {
        settings.negativeThresholdMinor = 30000;
        sender.fail = true;
        final usecase = build();

        await usecase();
        expect(settings.lastNegativeAlertDay, isNull);

        sender.fail = false;
        await usecase();
        expect(sender.calls, 1);
    });
}
