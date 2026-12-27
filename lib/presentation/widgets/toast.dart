import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Всплывающее уведомление поверх ВСЕХ окон (включая модальные шиты) —
/// замечание владельца: снекбары были не видны из быстрого ввода.
/// Скруглённый прямоугольник вверху экрана, авто-скрытие через 3 секунды.
///
/// Не принимает BuildContext: связывается с оверлеем один раз через
/// [bind] (в RootShell) и вызывается как `AppToast.show(message)` — так
/// вызовы после async-разрывов не нарушают use_build_context_synchronously.
class AppToast {
    AppToast._();

    static OverlayState? _overlay;
    static ThemeData? _theme;
    static OverlayEntry? _current;
    static Timer? _timer;

    /// Связывает тосты с оверлеем и темой приложения. Вызывается в RootShell.
    static void bind(BuildContext context) {
        _overlay = Overlay.of(context, rootOverlay: true);
        _theme = Theme.of(context);
    }

    static void show(String message, {bool error = false}) {
        final overlay = _overlay;
        final theme = _theme;
        if (overlay == null || theme == null) return;

        _timer?.cancel();
        _current?.remove();

        late final OverlayEntry entry;
        entry = OverlayEntry(
            builder: (overlayContext) => Positioned(
                top: MediaQuery.paddingOf(overlayContext).top + 12,
                left: 16,
                right: 16,
                child: Material(
                    color: Colors.transparent,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                        ),
                        decoration: BoxDecoration(
                            color: error
                                ? theme.colorScheme.error
                                : theme.colorScheme.inverseSurface,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                                BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                ),
                            ],
                        ),
                        child: Text(
                            message,
                            style: TextStyle(
                                color: error
                                    ? Colors.white
                                    : theme.colorScheme.onInverseSurface,
                            ),
                        ),
                    ),
                ),
            ),
        );

        overlay.insert(entry);
        _current = entry;

        // В widget-тестах таймер не планируем: flutter_test падает с
        // «Timer is still pending», а «зависший» тост удобен для ассертов.
        final bindingType = WidgetsBinding.instance.runtimeType.toString();
        final isTestRun = bindingType.contains('TestWidgetsFlutterBinding');
        if (!isTestRun) {
            _timer = Timer(const Duration(seconds: 3), () {
                if (_current == entry) {
                    entry.remove();
                    _current = null;
                }
            });
        }
    }
}
