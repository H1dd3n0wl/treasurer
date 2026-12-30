import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:treasurer/l10n/generated/app_localizations.dart';

import 'package:treasurer/presentation/quick_add/quick_add_sheet.dart';
import 'package:treasurer/presentation/screens/analytics/analytics_screen.dart';
import 'package:treasurer/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:treasurer/presentation/screens/history/history_screen.dart';
import 'package:treasurer/presentation/screens/settings/settings_screen.dart';
import 'package:treasurer/presentation/widgets/toast.dart';

/// Прозрачные системные панели (замечание владельца от 28.12: панель
/// навигации стала серой). Android 15+ рисует серую подложку под
/// 3-кнопочной навигацией, если приложение не запросило прозрачность.
/// Единый источник: применяется в main() при старте и в RootShell
/// (AnnotatedRegion на всех вкладках).
const SystemUiOverlayStyle kTransparentSystemOverlayStyle =
    SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: Brightness.light,
);

/// Корневой «каркас» приложения (PRD раздел 7): экраны переключаются
/// нижней панелью навигации, плавающая кнопка «+» открывает быстрый ввод.
/// Экран «Бюджет» удалён: порог — на дашборде, график — в аналитике.
class RootShell extends StatefulWidget {
    const RootShell({super.key});

    @override
    State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
    int _currentIndex = 0;

    /// IndexedStack сохраняет состояние каждой вкладки при переключении.
    static const List<Widget> _screens = [
        DashboardScreen(),
        HistoryScreen(),
        AnalyticsScreen(),
        SettingsScreen(),
    ];

    @override
    Widget build(BuildContext context) {
        // Связываем глобальные тосты с оверлеем и темой приложения.
        AppToast.bind(context);
        final AppLocalizations l10n = AppLocalizations.of(context)!;
        // AnnotatedRegion: держим панели прозрачными на всех вкладках
        // (иначе AppBar/переключение вкладок сбрасывает стиль).
        return AnnotatedRegion<SystemUiOverlayStyle>(
            value: kTransparentSystemOverlayStyle,
            child: Scaffold(
            // SafeArea: контент не заходит под строку состояния (замечание
            // с тестового запуска на телефоне). Нижний отступ не нужен —
            // NavigationBar обрабатывается Scaffold'ом.
            body: SafeArea(
                bottom: false,
                child: IndexedStack(
                    index: _currentIndex,
                    children: _screens,
                ),
            ),
            floatingActionButton: FloatingActionButton(
                onPressed: () => showQuickAddSheet(context),
                tooltip: l10n.fabTooltipAdd,
                child: const Icon(Icons.add),
            ),
            bottomNavigationBar: NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (int index) {
                    setState(() => _currentIndex = index);
                },
                destinations: [
                    NavigationDestination(
                        icon: const Icon(Icons.dashboard_outlined),
                        selectedIcon: const Icon(Icons.dashboard),
                        label: l10n.tabDashboard,
                    ),
                    NavigationDestination(
                        icon: const Icon(Icons.receipt_long_outlined),
                        selectedIcon: const Icon(Icons.receipt_long),
                        label: l10n.tabHistory,
                    ),
                    NavigationDestination(
                        icon: const Icon(Icons.pie_chart_outline),
                        selectedIcon: const Icon(Icons.pie_chart),
                        label: l10n.tabAnalytics,
                    ),
                    NavigationDestination(
                        icon: const Icon(Icons.settings_outlined),
                        selectedIcon: const Icon(Icons.settings),
                        label: l10n.tabSettings,
                    ),
                ],
            ),
        ),
        );
    }
}
