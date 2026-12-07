import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';

/// Primary action: dark ink block with an accent stripe on the left edge.
///
/// Use at most one per pane. [label] must come from the localization files.
class SwatchButton extends StatelessWidget {
  const SwatchButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final enabled = onPressed != null;
    final textStyle = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: style.onInk, fontWeight: FontWeight.w600);

    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.38,
        child: Material(
          color: style.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            splashColor: style.onInk.withValues(alpha: 0.12),
            highlightColor: style.onInk.withValues(alpha: 0.08),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: NuancierMetrics.primaryMinHeight,
              ),
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: NuancierMetrics.stripeWidth + NuancierMetrics.gapL,
                      right: NuancierMetrics.gapL + NuancierMetrics.gapXs,
                      top: NuancierMetrics.gapM,
                      bottom: NuancierMetrics.gapM,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 20, color: style.onInk),
                          const SizedBox(width: NuancierMetrics.gapS),
                        ],
                        Flexible(child: Text(label, style: textStyle)),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: NuancierMetrics.stripeWidth,
                    child: ColoredBox(color: style.accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary action: plain text with an ink underline bar.
///
/// Pairs with [SwatchButton] ("Done" next to "Next", "Cancel" next to "Save").
class UnderlineButton extends StatelessWidget {
  const UnderlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Delete or forget: text and underline in the "missing" status colour,
  /// never the accent.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final enabled = onPressed != null;
    final color = !enabled
        ? style.mutedText
        : destructive
        ? style.missing
        : style.ink;
    final textStyle = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: color, fontWeight: FontWeight.w500);

    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: NuancierMetrics.minTouchTarget,
            minWidth: NuancierMetrics.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: NuancierMetrics.gapS,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: color,
                      width: NuancierMetrics.buttonUnderlineWidth,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: NuancierMetrics.gapXs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18, color: color),
                        const SizedBox(width: NuancierMetrics.gapXs),
                      ],
                      Flexible(child: Text(label, style: textStyle)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
