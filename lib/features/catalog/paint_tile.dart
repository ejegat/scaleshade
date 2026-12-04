/// Shared pieces of the paint choosers (palette "Changer" and catalogue
/// matches): a paint row, its stock, the confidence of a match.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show MatchConfidence;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import 'catalog_repository.dart';
import 'match_repository.dart';

String capitalized(String s) => s[0].toUpperCase() + s.substring(1);

/// "2 pots", "1 pot (ouvert)" or "pas en stock".
String ownedText(CatalogEntry entry) {
  final stock = entry.stock;
  if (stock == null || stock.potCount == 0) return 'pas en stock';
  final open = stock.openCount > 0
      ? (stock.openCount >= stock.potCount
            ? ' (ouvert)'
            : ' (dont ${stock.openCount} ouvert)')
      : '';
  return '${plural(stock.potCount, 'pot')}$open';
}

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
    final owned = (entry.stock?.potCount ?? 0) > 0;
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.closeMatch,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.link, color: AppColors.closeMatchText),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.closeMatchText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in MatchConfidence.values)
                PillButton(
                  label: capitalized(c.label),
                  selected: value == c,
                  onTap: () => onChanged(c),
                ),
              if (noneLabel != null)
                PillButton(
                  label: noneLabel!,
                  selected: value == null,
                  onTap: () => onChanged(null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
