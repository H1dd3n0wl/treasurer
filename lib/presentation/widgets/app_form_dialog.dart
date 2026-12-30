import 'package:material_ui/material_ui.dart';

/// Содержимое единого диалога формы (решение владельца от 30.12: все
/// диалоги ввода — норма, порог, счёт, категория — ведут себя
/// одинаково). Возвращается из builder'а `showDialog`.
///
/// Поведение:
/// - стандартный [AlertDialog] по центру экрана с затемнением фона —
///   тот же вид, что у всех диалогов подтверждения в приложении;
/// - клавиатура (autofocus первого поля — забота вызывающего кода)
///   поднимает диалог штатным механизмом Dialog (viewInsets);
/// - длинный контент не переполняется: максимальная высота контента —
///   «высота экрана минус клавиатура» минус запас на заголовок/кнопки;
///   что не влезло — скроллится внутри карточки, ряд кнопок остаётся
///   видимым всегда. Это структурный фикс overflow от 28.12: раньше
///   высота контента ничем не ограничивалась, из-за чего карточка и
///   была приклеена к верху экрана.
Widget buildFormDialog({
    required BuildContext dialogContext,
    required String title,
    required List<Widget> children,
    required List<Widget> actions,
}) {
    return LayoutBuilder(
        builder: (context, constraints) {
            // Высота клавиатуры на момент построения; при её появлении
            // MediaQuery меняется и диалог перестроится.
            final keyboard = MediaQuery.viewInsetsOf(dialogContext).bottom;
            // Видимое пространство (экран минус клавиатура) минус запас
            // ~180 на вертикальный «хром» AlertDialog (заголовок,
            // отступы, ряд кнопок).
            final maxContentHeight = constraints.maxHeight - keyboard - 180;
            return AlertDialog(
                title: Text(title),
                content: ConstrainedBox(
                    constraints: BoxConstraints(
                        // На очень низких экранах (landscape) не даём
                        // контенту исчезнуть: минимум 120.
                        maxHeight: maxContentHeight < 120
                            ? 120
                            : maxContentHeight,
                    ),
                    child: SingleChildScrollView(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: children,
                        ),
                    ),
                ),
                actions: actions,
            );
        },
    );
}
