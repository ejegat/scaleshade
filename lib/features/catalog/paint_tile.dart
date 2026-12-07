/// Shared pieces of the paint choosers (palette "Changer" and catalogue
/// matches): a paint row, its stock, the confidence of a match.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show MatchConfidence;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/swatch_dot.dart';
import 'catalog_repository.dart';
import 'match_repository.dart';
import '../stock/pot_count.dart';

String capitalized(String s) => s[0].toUpperCase() + s.substring(1);

/// "pot fermé", "pot ouvert", "vide" or "pas en stock".
String ownedText(CatalogEntry entry) => stockText(entry.stock);

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class PickerHint extends StatelessWidget {
  const PickerHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
    );
  }
}

/// Confidence of a match, coloured as in the palette.
class ConfidenceChip extends StatelessWidget {
  const ConfidenceChip(this.confidence, {super.key});

  final MatchConfidence confidence;

  @override
  Widget build(BuildContext context) {
    final approximate = confidence == MatchConfidence.approximate;
    return StatusChip(
      label: capitalized(confidence.label),
      background: approximate ? AppColors.partial : AppColors.closeMatch,
      foreground: approximate
          ? AppColors.partialText
          : AppColors.closeMatchText,
    );
  }
}

/// A catalogue paint to choose, as a dense Nuancier [PaintCard]: colour
/// strip, code, brand and name, stock status; ink frame when [selected].
/// [trailing] holds what qualifies it (confidence of a match, its source).
class PaintChoiceCard extends StatelessWidget {
  const PaintChoiceCard({
    super.key,
    required this.entry,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final CatalogEntry entry;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
      child: PaintCard(
        dense: true,
        paintColor: Color(entry.paint.color),
        brand: entry.brand.name,
        code: entry.paint.code,
        name: entry.paint.name,
        statusTone: stockTone(entry.stock),
        statusLabel: stockText(entry.stock),
        selected: selected,
        onTap: onTap,
        trailing: trailing,
      ),
    );
  }
}

/// A paint to choose: colour, brand and code, name, stock.
class PaintTile extends StatelessWidget {
  const PaintTile({
    super.key,
    required this.entry,
    required this.selected,
    required this.onTap,
    this.badge,
    this.note,
    this.onForget,
  });

  final CatalogEntry entry;
  final bool selected;
  final VoidCallback onTap;
  final Widget? badge;

  /// Small grey text after the badge (source of a match).
  final String? note;

  /// Forgets a personal match; null when it cannot be forgotten.
  final VoidCallback? onForget;

  @override
  Widget build(BuildContext context) {
    final owned = hasPot(entry.stock);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFFDF4EC) : const Color(0xFFF7F5F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: selected
              ? const BorderSide(color: AppColors.accent, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                ColorTile(color: Color(entry.paint.color)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: entry.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(text: '  ${entry.paint.name}'),
                          ],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        ownedText(entry),
                        style: TextStyle(
                          fontSize: 13,
                          color: owned
                              ? AppColors.inStockText
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[const SizedBox(width: 8), badge!],
                if (note != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    note!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (onForget != null)
                  SizedBox(
                    width: kMinTouchTarget,
                    child: IconButton(
                      onPressed: onForget,
                      icon: const Icon(Icons.link_off, size: 20),
                      tooltip: 'Oublier cette correspondance',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Highlighted box asking how close two paints are: "Exacte", "Proche",
/// "Approchante", plus an optional "no match" choice ([noneLabel]).
class MatchConfidencePanel extends StatelessWidget {
  const MatchConfidencePanel({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.noneLabel,
  });

  final String title;

  /// Current choice; null for [noneLabel] (or nothing chosen yet).
  final MatchConfidence? value;
  final ValueChanged<MatchConfidence?> onChanged;
  final String? noneLabel;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.surface,
        border: Border.all(color: style.outline),
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          NuancierMetrics.gapL,
          NuancierMetrics.gapM,
          NuancierMetrics.gapL,
          NuancierMetrics.gapXs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.link, color: style.ink),
                const SizedBox(width: NuancierMetrics.gapS),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            // Single choice: the level of the match (or no match).
            FilterTabs<MatchConfidence?>(
              options: [
                for (final c in MatchConfidence.values)
                  FilterOption(c, capitalized(c.label)),
                if (noneLabel != null) FilterOption(null, noneLabel!),
              ],
              // Nothing chosen yet (and no "none" choice): no tab underlined.
              selected: value,
              onSelected: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
