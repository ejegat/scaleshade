/// The « Couleur » row of the planning: what stands out in the tree.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import 'ahead_panel.dart';
import 'kit_progress.dart';
import 'planning_tree.dart';
import '../variants/variant_data.dart' show SwatchLabel;

/// « Couleur » : « Toutes », « Assemblage seul » (lot 11), « Bloquées »
/// (lot 12; one choice with the colours), then one swatch per colour used, with its code
/// and painted/total (the former « Peinture » card, lot 10). A touch
/// filters the tree on it, a second touch takes the filter off. The row
/// scrolls sideways when the colours do not fit.
class PlanningFilter extends StatelessWidget {
  const PlanningFilter({
    super.key,
    required this.swatches,
    required this.counts,
    required this.selected,
    required this.onSelected,
    required this.only,
    required this.onOnly,
    this.withDecals = false,
  });

  final List<SwatchReview> swatches;

  /// The kit has decals: the « Décalques » tab shows.
  final bool withDecals;

  /// Painted and placed colours, by swatch id (none for a colour only
  /// marked, without part).
  final Map<int, SwatchCount> counts;
  final int? selected;
  final ValueChanged<int?> onSelected;

  /// « Assemblage seul » (lot 11) and « Bloquées » (lot 12), right after
  /// « Toutes ».
  final PlanningOnly? only;
  final ValueChanged<PlanningOnly> onOnly;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final all = selected == null && only == null;

    /// An underlined tab, as « Toutes ».
    Widget tab({
      required bool on,
      required VoidCallback onTap,
      required String label,
      IconData? icon,
    }) => Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: NuancierMetrics.minTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: on ? style.ink : Colors.transparent,
                width: NuancierMetrics.underlineWidth,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: on ? style.ink : style.mutedText),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                  color: on ? style.ink : style.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Row(
      children: [
        Text(
          'Couleur',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: style.mutedText),
        ),
        const SizedBox(width: NuancierMetrics.gapM),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                tab(on: all, onTap: () => onSelected(null), label: 'Toutes'),
                const SizedBox(width: NuancierMetrics.gapS),
                tab(
                  on: only == PlanningOnly.assembly,
                  onTap: () => onOnly(PlanningOnly.assembly),
                  label: 'Assemblage seul',
                  icon: assemblyIcon,
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                tab(
                  on: only == PlanningOnly.blocked,
                  onTap: () => onOnly(PlanningOnly.blocked),
                  label: 'Bloquées',
                  icon: Icons.close,
                ),
                if (withDecals) ...[
                  const SizedBox(width: NuancierMetrics.gapS),
                  tab(
                    on: only == PlanningOnly.decals,
                    onTap: () => onOnly(PlanningOnly.decals),
                    label: 'Décalques',
                    icon: Icons.diamond_outlined,
                  ),
                ],
                Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.symmetric(
                    horizontal: NuancierMetrics.gapS,
                  ),
                  color: AppColors.borderLight,
                ),
                for (final r in swatches)
                  Padding(
                    padding: const EdgeInsets.only(right: NuancierMetrics.gapS),
                    child: _FilterSwatch(
                      review: r,
                      count: counts[r.swatch.id],
                      selected: r.swatch.id == selected,
                      onTap: () => onSelected(
                        r.swatch.id == selected ? null : r.swatch.id,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One colour of the filter: dot, code, painted/total; framed in ink
/// when chosen.
class _FilterSwatch extends StatelessWidget {
  const _FilterSwatch({
    required this.review,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final SwatchReview review;
  final SwatchCount? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final complete = count != null && count.painted == count.total;
    return Semantics(
      button: true,
      selected: selected,
      label:
          'Couleur ${review.swatch.label}, ${review.swatch.manualCode}'
          '${count == null ? '' : ', ${count.painted} sur ${count.total} peintes'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        child: Container(
          height: NuancierMetrics.minTouchTarget,
          padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(NuancierMetrics.radius),
            border: Border.all(
              color: selected ? AppColors.text : AppColors.borderLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwatchDot(
                number: review.swatch.label,
                color: review.color,
                size: 26,
              ),
              const SizedBox(width: 6),
              Text(
                review.swatch.manualCode,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '${count.painted}/${count.total}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              if (complete) ...[
                const SizedBox(width: 2),
                const Icon(Icons.check, size: 16, color: AppColors.inStockText),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
