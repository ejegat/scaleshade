import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';

/// Compact − value + counter in the Nuancier style: one framed block with
/// square-ish corners, thin separators and 44 px touch targets.
///
/// Pass null to [onDecrement] or [onIncrement] to disable that side
/// (for example − at 0). Semantic labels come from the localization files.
class NuancierCounter extends StatelessWidget {
  const NuancierCounter({
    super.key,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    required this.decrementLabel,
    required this.incrementLabel,
  });

  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final String decrementLabel;
  final String incrementLabel;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final frame = Theme.of(context).colorScheme.outline;
    final valueStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: style.ink,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Material(
      color: style.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        side: BorderSide(color: frame),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: NuancierMetrics.minTouchTarget,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CounterButton(
              icon: Icons.remove,
              label: decrementLabel,
              onTap: onDecrement,
            ),
            _Separator(color: style.outline),
            SizedBox(
              width: 36,
              child: Center(
                child: Semantics(
                  value: '$value',
                  child: Text('$value', style: valueStyle),
                ),
              ),
            ),
            _Separator(color: style.outline),
            _CounterButton(
              icon: Icons.add,
              label: incrementLabel,
              onTap: onIncrement,
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: NuancierMetrics.minTouchTarget,
          child: Icon(
            icon,
            size: 20,
            color: enabled ? style.ink : style.outline,
          ),
        ),
      ),
    );
  }
}

class _Separator extends StatelessWidget {
  const _Separator({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 1, child: ColoredBox(color: color));
  }
}
