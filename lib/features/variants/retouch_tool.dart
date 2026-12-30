/// Tool « Peinture » of the guided entry in a variant (brick 9): a placed
/// part touched, its colours in the variant are changed, or put back to the
/// matching. Nothing is placed nor moved: that belongs to the original.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ColourMark;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/colour_selector_dialog.dart';
import '../placements/placement_repository.dart';
import '../placements/placement_tool.dart';
import '../placements/step_view.dart';
import '../../core/utils/paint_name.dart';
import 'target_dialog.dart';
import 'variant_data.dart';
import 'variant_repository.dart';

/// Name shown under the code of a colour; null when it says nothing more.
String? shownPaintName(SwatchReview review) {
  final paint = review.paint;
  if (paint == null) return null;
  final name = paintNameAfterCode(review.swatch.manualCode, paint.paint.name);
  return name.isEmpty ? null : name;
}

class RetouchTool extends PlacementTool {
  RetouchTool(super.host, this.scheme);

  final SchemeKey scheme;

  VariantRepository get _repo => ref.read(variantRepositoryProvider);
  int get _variantId => scheme.variantId!;

  @override
  String get label => 'Peinture';

  @override
  String hint(StepView view) =>
      'Touchez une pièce pour changer ses couleurs dans cette variante, même '
      'si l’original la monte sans peinture.';

  @override
  Future<void> tapPage(StepView view, Offset point) async =>
      snack('Une variante ne pose pas de pièce : touchez-en une déjà posée.');

  void tapMark(ColourMark mark) =>
      snack('Un repère de couleur suit la correspondance de la variante.');

  /// Colours of a placed part in the variant.
  Future<void> edit(PlacedPart placed) async {
    final view = this.view;
    if (view == null) return;
    final id = placed.placement.id;
    final current = {for (final c in placed.colours) c.swatchId};
    final timing = {
      for (final c in placed.colours)
        c.swatchId: view.afterStep(c.paintAfterStepId),
    };
    final result = await showColourSelector(
      context,
      partLabel: placed.partLabel,
      stepNumber: view.step.step.number,
      steps: view.paintSteps,
      paintAfter: timing,
      swatches: view.swatches,
      looks: view.looks,
      paintNames: view.paintNames,
      selected: current,
      retouched: placed.retouched,
      onNewColour: _newColour,
    );
    switch (result) {
      case ColoursChosen(:final swatchIds, :final paintAfter):
        final same =
            swatchIds.length == current.length &&
            swatchIds.containsAll(current) &&
            swatchIds.every((s) => paintAfter[s] == timing[s]);
        if (same) return _repo.deleteUnusedColours(_variantId);
        final before = await _repo.retouch(
          _variantId,
          id,
          swatchIds,
          paintAfter: paintAfter,
        );
        if (!mounted) return;
        snack(
          '${placed.partLabel} retouchée',
          onUndo: () => _repo.restore(before),
        );
      case PlacedActionChosen(action: PlacedAction.reset):
        final before = await _repo.resetPlacement(_variantId, id);
        if (!mounted) return;
        snack(
          '${placed.partLabel} suit à nouveau la correspondance',
          onUndo: () => _repo.restore(before),
        );
      case PlacedActionChosen() || null:
        // A colour added, then nothing chosen: it goes.
        await _repo.deleteUnusedColours(_variantId);
    }
  }

  Future<NewColour?> _newColour() async {
    final choice = await showTargetDialog(context);
    if (choice is! ColourTarget) return null;
    final id = await _repo.addColour(_variantId, choice.asked);
    final data = (await _repo.variantsOf(scheme.kitId))
        .firstWhere((v) => v.id == _variantId);
    final swatch = SchemeColours(
      swatches: const [],
      data: data,
    ).swatches.firstWhere((s) => s.id == id);
    final review = ref.read(reviewerProvider)(swatch);
    return (
      swatch: swatch,
      look: (number: swatch.label, color: review.color),
      name: shownPaintName(review),
    );
  }

  /// The colours of the variant.
  @override
  Widget panel(StepView view) {
    final reviews = ref.watch(schemeProvider(scheme))?.reviews ?? const [];
    final retouched = view.colours?.data?.placements.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          retouched == 0
              ? 'Aucune pièce retouchée : toutes suivent la correspondance.'
              : '${plural(retouched, 'pièce')} retouchée${retouched > 1 ? 's' : ''} '
                    'dans la maquette.',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: NuancierMetrics.gapM),
        for (final r in reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
            child: Row(
              children: [
                SwatchDot(number: r.swatch.label, color: r.color, size: 28),
                const SizedBox(width: NuancierMetrics.gapS),
                Expanded(
                  child: Text(
                    [r.swatch.manualCode, ?shownPaintName(r)].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
