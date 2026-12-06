/// The preparation of a kit, in the order of parcours 1 (decided with Eric
/// on 06/12/2026): notice → colours → sprues → steps → placements → palette
/// and summary → launch. Each step is done when the data it produces exists.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../manual/manual_repository.dart';
import '../palette/palette_repository.dart';
import '../placements/placement_repository.dart';
import '../reading/colour_table_repository.dart';
import '../steps/step_repository.dart';

/// The tabs of a kit, in preparation order.
enum PrepStep {
  fiche('Fiche', ''),
  notice('Notice', 'importez les pages de la notice (photos ou PDF).'),
  colours('Couleurs', 'lisez le tableau des couleurs et validez-le.'),
  sprues('Grappes', 'déclarez les grappes de la boîte.'),
  steps('Étapes', 'découpez la notice en étapes et validez-les.'),
  placements('Pastilles', 'posez les couleurs sur les pièces.'),
  palette(
    'Palette et bilan',
    'choisissez le schéma et vérifiez le bilan, puis lancez la maquette.',
  );

  const PrepStep(this.label, this.hint);

  /// Tab label, without its number.
  final String label;

  /// What is left to do, after "Prochaine étape : <label> — ".
  final String hint;

  /// Number shown on the tab (1 for the fiche).
  int get number => index + 1;

  /// The steps that can be done; the palette is the final review.
  static const tracked = [notice, colours, sprues, steps, placements];
}

/// Which preparation steps are done.
class PreparationProgress {
  const PreparationProgress(this.done);

  final Set<PrepStep> done;

  /// The first step left to do; null when all of them are done.
  PrepStep? get next =>
      PrepStep.tracked.where((s) => !done.contains(s)).firstOrNull;

  int get doneCount => done.length;
}

/// Works out the progress from the kit's data.
PreparationProgress preparationProgress({
  required int pages,
  required int swatches,
  required int rowsToCheck,
  required int sprues,
  required int steps,
  required int proposedSteps,
  required int placements,
  int proposedPlacements = 0,
}) {
  return PreparationProgress({
    if (pages > 0) PrepStep.notice,
    if (swatches > 0 && rowsToCheck == 0) PrepStep.colours,
    if (sprues > 0) PrepStep.sprues,
    if (steps > 0 && proposedSteps == 0) PrepStep.steps,
    if (placements > 0 && proposedPlacements == 0) PrepStep.placements,
  });
}

/// The preparation of a kit; null while its data is loading.
final preparationProvider = Provider.family<PreparationProgress?, int>((
  ref,
  kitId,
) {
  final pages = ref.watch(manualPagesProvider(kitId)).value;
  final swatches = ref.watch(swatchesProvider(kitId)).value;
  final rows = ref.watch(colourTableRowsProvider(kitId)).value;
  final sprues = ref.watch(spruesProvider(kitId)).value;
  final steps = ref.watch(stepsProvider(kitId)).value;
  final placements = ref.watch(placementsWithProposalsProvider(kitId)).value;
  if (pages == null ||
      swatches == null ||
      rows == null ||
      sprues == null ||
      steps == null ||
      placements == null) {
    return null;
  }
  return preparationProgress(
    pages: pages.length,
    swatches: swatches.length,
    rowsToCheck: rows.where((ColourTableRow r) => r.swatchId == null).length,
    sprues: sprues.length,
    steps: steps.length,
    proposedSteps: steps.where((s) => s.zones.any((z) => z.isProposed)).length,
    placements: placements.where((p) => !p.isProposed).length,
    proposedPlacements: placements.where((p) => p.isProposed).length,
  );
});
