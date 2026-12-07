/// Shared pieces of the paint choosers (palette "Changer" and catalogue
/// matches): a paint card, its stock, the confidence of a match.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show MatchConfidence;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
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
