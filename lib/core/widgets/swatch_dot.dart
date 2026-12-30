import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/nuancier_style.dart';

/// Numbered circle in the paint's colour: a swatch of the kit's palette
/// (charter). The number is black or white, whichever reads best.
class SwatchDot extends StatelessWidget {
  const SwatchDot({
    super.key,
    required this.number,
    required this.color,
    this.size = 32,
  });

  /// « 5 », or « 5a » and « V1 » for the colours of a variant.
  final String number;

  /// ARGB colour; null when the paint is not known yet (grey outline).
  final int? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fill = color == null ? AppColors.surface : Color(color!);
    final dark = fill.computeLuminance() < 0.4;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: color == null || fill.computeLuminance() > 0.7
            ? Border.all(color: AppColors.border)
            : null,
      ),
      child: Text(
        number,
        style: TextStyle(
          fontSize: size * 0.44,
          fontWeight: FontWeight.w600,
          color: dark ? Colors.white : AppColors.text,
        ),
      ),
    );
  }
}

/// Small rounded label with a status colour, as "En stock" or "Manquante".
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: foreground,
        ),
      ),
    );
  }
}
