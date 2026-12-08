import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';

/// Visual tone of a status tag. Map the domain state (pot closed / opened /
/// empty, paint missing, to buy) to one of these in the calling screen.
enum StatusTone {
  inStock,
  opened,
  missing,
  toBuy,

  /// Ordered, on its way (shopping list): neutral ink.
  ordered,
}

/// Status tag: icon + label above a coloured underline bar.
///
/// Status is never carried by colour alone: the icon and [label] always show.
/// [label] must come from the localization files.
class StatusTag extends StatelessWidget {
  const StatusTag({
    super.key,
    required StatusTone this.tone,
    required this.label,
  }) : color = null,
       icon = null;

  /// A tag for a state outside [StatusTone] (a match level, the user's own
  /// choice), with the same look.
  const StatusTag.custom({
    super.key,
    required this.label,
    required Color this.color,
    required IconData this.icon,
  }) : tone = null;

  final StatusTone? tone;
  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final barColor = color ?? _color(style);
    final textStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      fontWeight: FontWeight.w500,
    );

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: barColor,
              width: NuancierMetrics.underlineWidth,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: NuancierMetrics.gapXs - 1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon ?? _icon, size: 16, color: barColor),
              const SizedBox(width: NuancierMetrics.gapXs),
              // A narrow card shortens the label rather than overflowing;
              // the semantic label above stays whole.
              Flexible(
                child: Text(
                  label,
                  style: textStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _color(NuancierStyle style) => switch (tone!) {
    StatusTone.inStock => style.inStock,
    StatusTone.opened => style.opened,
    StatusTone.missing => style.missing,
    StatusTone.toBuy => style.toBuy,
    StatusTone.ordered => style.ink,
  };

  IconData get _icon => switch (tone!) {
    StatusTone.inStock => Icons.check,
    StatusTone.opened => Icons.water_drop_outlined,
    StatusTone.missing => Icons.close,
    StatusTone.toBuy => Icons.shopping_cart_outlined,
    StatusTone.ordered => Icons.local_shipping_outlined,
  };
}
