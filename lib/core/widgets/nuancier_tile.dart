import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';

/// A selectable row in the Nuancier style, framed as a [PaintCard]: white,
/// 1 px outline, 4 px corners, a 2 px ink frame when [selected].
class NuancierTile extends StatelessWidget {
  const NuancierTile({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final corners = BorderRadius.circular(NuancierMetrics.radius);
    return Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
      child: Semantics(
        selected: selected,
        child: Material(
          color: style.surface,
          shape: RoundedRectangleBorder(
            borderRadius: corners,
            side: BorderSide(
              color: selected ? style.ink : style.outline,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(borderRadius: corners, onTap: onTap, child: child),
        ),
      ),
    );
  }
}
