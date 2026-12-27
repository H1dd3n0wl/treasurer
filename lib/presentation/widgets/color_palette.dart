import 'package:material_ui/material_ui.dart';

/// Фиксированная палитра цветов для счетов и категорий (PRD 6.2, 6.3 —
/// владелец выбирает цвет вручную).
const List<int> appPaletteColors = [
    0xFFEF5350, // красный
    0xFFFFA726, // оранжевый
    0xFFFFCA28, // жёлтый
    0xFF66BB6A, // зелёный
    0xFF26A69A, // бирюзовый
    0xFF26C6DA, // голубой
    0xFF42A5F5, // синий
    0xFF5C6BC0, // индиго
    0xFFAB47BC, // фиолетовый
    0xFFEC407A, // розовый
    0xFF8D6E63, // коричневый
    0xFF90A4AE, // серо-синий
];

/// Строка выбираемых цветовых кружков.
class ColorPalettePicker extends StatelessWidget {
    const ColorPalettePicker({
        super.key,
        required this.selectedColor,
        required this.onChanged,
    });

    final int selectedColor;
    final ValueChanged<int> onChanged;

    @override
    Widget build(BuildContext context) {
        return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
                for (final color in appPaletteColors)
                    GestureDetector(
                        onTap: () => onChanged(color),
                        child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                                color: Color(color),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: selectedColor == color
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                        : Colors.transparent,
                                    width: 3,
                                ),
                            ),
                        ),
                    ),
            ],
        );
    }
}
