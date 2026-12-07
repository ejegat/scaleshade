import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show PaletteSwatch;
import '../../core/theme/app_colors.dart';
import '../../core/widgets/swatch_dot.dart';
import '../steps/zone_editor.dart' show DashedRectPainter;
import 'step_page_view.dart' show SwatchLook;

/// What Eric did in the colour selector of a placed part.
sealed class SelectorResult {
  const SelectorResult();
}

/// The colours of the part at this step (empty: fitted unpainted).
class ColoursChosen extends SelectorResult {
  const ColoursChosen(this.swatchIds);

  final Set<int> swatchIds;
}

/// Something else to do with a part already placed.
enum PlacedAction { changePart, move, remove }

class PlacedActionChosen extends SelectorResult {
  const PlacedActionChosen(this.action);

  final PlacedAction action;
}

/// Asks the colours of [partLabel] at this step: the palette, one or more
/// colours ticked. [proposed] colours (marks posed near the part) come
/// ticked, in dashed outline, until Eric touches them. A part [placed]
/// already also offers to change, move or remove it. Null if closed.
Future<SelectorResult?> showColourSelector(
  BuildContext context, {
  required String partLabel,
  required int stepNumber,
  required List<PaletteSwatch> swatches,
  required Map<int, SwatchLook> looks,
  Map<int, String> paintNames = const {},
  Set<int> selected = const {},
  Set<int> proposed = const {},
  bool placed = false,
}) {
  return showDialog<SelectorResult>(
    context: context,
    builder: (_) => _ColourSelector(
      partLabel: partLabel,
      stepNumber: stepNumber,
      swatches: swatches,
      looks: looks,
      paintNames: paintNames,
      selected: selected,
      proposed: proposed,
      placed: placed,
    ),
  );
}

class _ColourSelector extends StatefulWidget {
  const _ColourSelector({
    required this.partLabel,
    required this.stepNumber,
    required this.swatches,
    required this.looks,
    required this.paintNames,
    required this.selected,
    required this.proposed,
    required this.placed,
  });

  final String partLabel;
  final int stepNumber;
  final List<PaletteSwatch> swatches;
  final Map<int, SwatchLook> looks;
  final Map<int, String> paintNames;
  final Set<int> selected;
  final Set<int> proposed;
  final bool placed;

  @override
  State<_ColourSelector> createState() => _ColourSelectorState();
}

class _ColourSelectorState extends State<_ColourSelector> {
  late final _ticked = {...widget.selected, ...widget.proposed};

  /// Proposed colours Eric has not touched yet.
  late final _unconfirmed = widget.proposed.difference(widget.selected);

  void _toggle(int id) => setState(() {
    _unconfirmed.remove(id);
    if (!_ticked.remove(id)) _ticked.add(id);
  });

  void _close(SelectorResult result) => Navigator.pop(context, result);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        'Couleurs de ${widget.partLabel} · étape ${widget.stepNumber}',
      ),
      content: SizedBox(
        width: 600,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _unconfirmed.isEmpty
                  ? 'Cochez une ou plusieurs couleurs, ou « Aucune » pour '
                        'une pièce montée sans peinture.'
                  : 'En pointillé : les couleurs des repères posés près de '
                        'la pièce, cochées d’office. Touchez-en une pour la '
                        'retirer.',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in widget.swatches)
                  _ColourToggle(
                    swatch: s,
                    look: widget.looks[s.id],
                    paintName: widget.paintNames[s.id],
                    ticked: _ticked.contains(s.id),
                    proposed: _unconfirmed.contains(s.id),
                    onTap: () => _toggle(s.id),
                  ),
              ],
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        if (widget.placed)
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: () =>
                    _close(const PlacedActionChosen(PlacedAction.changePart)),
                icon: const Icon(Icons.tag),
                label: const Text('Changer la pièce'),
              ),
              TextButton.icon(
                onPressed: () =>
                    _close(const PlacedActionChosen(PlacedAction.move)),
                icon: const Icon(Icons.open_with),
                label: const Text('Déplacer'),
              ),
              TextButton.icon(
                onPressed: () =>
                    _close(const PlacedActionChosen(PlacedAction.remove)),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Retirer la pièce'),
              ),
            ],
          )
        else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => _close(const ColoursChosen({})),
              child: const Text('Aucune'),
            ),
            FilledButton(
              onPressed: _ticked.isEmpty
                  ? null
                  : () => _close(ColoursChosen({..._ticked})),
              child: const Text('Valider'),
            ),
          ],
        ),
      ],
    );
  }
}

/// A palette colour in the selector: ticked with an orange outline and a
/// check mark; a proposal not confirmed yet has a dashed outline.
class _ColourToggle extends StatelessWidget {
  const _ColourToggle({
    required this.swatch,
    required this.look,
    required this.paintName,
    required this.ticked,
    required this.proposed,
    required this.onTap,
  });

  final PaletteSwatch swatch;
  final SwatchLook? look;
  final String? paintName;
  final bool ticked;
  final bool proposed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tile = Material(
      color: ticked ? AppColors.surface : AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: ticked && !proposed
            ? const BorderSide(color: AppColors.accent, width: 2)
            : const BorderSide(color: Colors.transparent, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 138,
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              SwatchDot(number: swatch.number, color: look?.color),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      swatch.manualCode,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (paintName != null)
                      Text(
                        paintName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                ticked ? Icons.check_box : Icons.check_box_outline_blank,
                size: 22,
                color: ticked ? AppColors.accent : AppColors.border,
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      checked: ticked,
      label:
          'Couleur ${swatch.number}, ${swatch.manualCode}'
          '${proposed ? ', proposée' : ''}',
      excludeSemantics: true,
      child: proposed
          ? CustomPaint(
              foregroundPainter: const DashedRectPainter(
                color: AppColors.accent,
                width: 2,
              ),
              child: tile,
            )
          : tile,
    );
  }
}
