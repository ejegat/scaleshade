import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Rounded filter or choice button from the charter: dark when selected,
/// dashed border for "add" actions.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.dashed = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? AppColors.railTextSelected
        : dashed
        ? AppColors.textSecondary
        : AppColors.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.text : AppColors.surface,
        shape: StadiumBorder(
          // Flutter has no built-in dashed border: "add" buttons get a
          // darker grey outline and grey text instead.
          side: BorderSide(
            color: selected
                ? AppColors.text
                : dashed
                ? const Color(0xFFA8A39A)
                : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: kMinTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(fontSize: 15, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
