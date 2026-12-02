import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Rounded square showing a paint's colour. Very light colours get a border
/// so they stay visible on white.
class ColorTile extends StatelessWidget {
  const ColorTile({super.key, required this.color, this.size = 32});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size / 4),
        border: color.computeLuminance() > 0.7
            ? Border.all(color: AppColors.borderLight)
            : null,
      ),
    );
  }
}
