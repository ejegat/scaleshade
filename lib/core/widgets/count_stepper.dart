import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// "− 2 +" counter with large touch targets.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.decreaseLabel = 'Retirer un',
    this.increaseLabel = 'Ajouter un',
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final String decreaseLabel;
  final String increaseLabel;

  Widget _button(IconData icon, String tooltip, VoidCallback? onPressed) {
    return SizedBox.square(
      dimension: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(kMinTouchTarget),
        ),
        child: Icon(icon, semanticLabel: tooltip),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(
          Icons.remove,
          decreaseLabel,
          value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 56,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppFonts.title,
              fontWeight: FontWeight.w600,
              fontSize: 28,
              color: AppColors.text,
            ),
          ),
        ),
        _button(
          Icons.add,
          increaseLabel,
          value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
