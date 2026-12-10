import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';
import 'status_tag.dart';
import '../utils/paint_name.dart';

/// Paint card in the Nuancier style: a full-height colour strip on the left,
/// then code, brand and name, status and an optional type badge.
///
/// All strings come from the caller (localized or catalogue data).
class PaintCard extends StatelessWidget {
  const PaintCard({
    super.key,
    required this.paintColor,
    required this.brand,
    required this.code,
    required this.name,
    required this.statusTone,
    required this.statusLabel,
    this.typeLabel,
    this.selected = false,
    this.onTap,
    this.swatchIcon,
    this.trailing,
    this.dense = false,
  });

  final Color paintColor;
  final String brand;
  final String code;
  final String name;
  final StatusTone statusTone;
  final String statusLabel;

  /// Metallic, clear, wash… (a flat strip cannot show sheen).
  final String? typeLabel;

  final bool selected;
  final VoidCallback? onTap;

  /// Icon drawn in the colour strip, for an item with no paint colour (a
  /// consumable on a neutral strip).
  final IconData? swatchIcon;

  /// Controls at the right of the card (counters, a secondary action), kept
  /// out of the card's own semantic label so each stays reachable.
  final Widget? trailing;

  /// Lower card for long lists: the status sits on the code line and the
  /// padding is tighter. The colour strip still spans the full height.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final text = Theme.of(context).textTheme;

    final codeStyle = text.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final subStyle = text.bodySmall?.copyWith(color: style.mutedText);

    final semantics = joinShown([
      brand,
      code,
      name,
      statusLabel,
      ?typeLabel,
    ], ', ');

    final tags = [
      StatusTag(tone: statusTone, label: statusLabel),
      if (typeLabel != null) _TypeBadge(label: typeLabel!),
    ];
    final subtitle = Text(
      joinShown([brand, name], ' · '),
      style: subStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final lines = dense
        ? [
            Row(
              children: [
                Flexible(
                  flex: 3,
                  child: Text(
                    code,
                    style: codeStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // A narrow card shortens the tags rather than overflowing.
                for (final tag in tags) ...[
                  const SizedBox(width: NuancierMetrics.gapM),
                  Flexible(flex: 2, child: tag),
                ],
              ],
            ),
            const SizedBox(height: 2),
            subtitle,
          ]
        : [
            Text(code, style: codeStyle),
            subtitle,
            const SizedBox(height: NuancierMetrics.gapS),
            Wrap(
              spacing: NuancierMetrics.gapS,
              runSpacing: NuancierMetrics.gapXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: tags,
            ),
          ];

    final description = Semantics(
      label: semantics,
      button: onTap != null,
      selected: selected,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: NuancierMetrics.swatchWidth,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: paintColor,
                border: Border(right: BorderSide(color: style.outline)),
              ),
              child: swatchIcon == null
                  ? null
                  : Icon(swatchIcon, color: style.mutedText),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: NuancierMetrics.gapM,
                vertical: dense
                    ? NuancierMetrics.gapS
                    : NuancierMetrics.gapS + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: lines,
              ),
            ),
          ),
        ],
      ),
    );

    return Material(
      color: style.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        side: BorderSide(
          color: selected ? style.ink : style.outline,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: dense
                ? NuancierMetrics.denseCardMinHeight
                : NuancierMetrics.cardMinHeight,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: description),
                if (trailing case final trailing?)
                  Padding(
                    padding: const EdgeInsets.only(right: NuancierMetrics.gapM),
                    child: Center(widthFactor: 1, child: trailing),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: style.outline),
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: NuancierMetrics.gapXs + 2,
          vertical: 2,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: style.mutedText),
        ),
      ),
    );
  }
}
