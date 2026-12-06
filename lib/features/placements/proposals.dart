/// Turns the colour codes read next to the parts (brick 7c) into placements
/// proposed to Eric, "à vérifier" (brick 7c-2). Pure Dart: what is read
/// decides nothing; Eric validates, changes or removes each proposal.
library;

import '../../core/database/app_database.dart' show Part, PaletteSwatch;
import '../reading/part_codes.dart' show CodeMark;
import '../steps/step_repository.dart' show StepWithZones;
import 'placement_repository.dart';

/// The placements the codes read on each page ([marks], by page id)
/// propose. A code goes to the step whose zone holds it, with the swatch of
/// the same code ([swatches]: those of the scheme shown first). The point is
/// the middle of the printed box. A proposal is unsure when no part is next
/// to the code, when another part is as close, when its part is unused, or
/// unknown while the parts plan lists the kit's parts ([parts]).
List<ProposedPlacement> proposalsFrom({
  required Map<int, List<CodeMark>> marks,
  required List<StepWithZones> steps,
  required List<PaletteSwatch> swatches,
  required List<Part> parts,
}) {
  final swatchOf = <String, int>{};
  for (final s in swatches) {
    swatchOf.putIfAbsent(s.manualCode, () => s.id);
  }
  final known = {for (final p in parts) p.reference: p};
  final hasPlan = parts.any((p) => p.fromPlan);
  final proposed = <ProposedPlacement>[];
  for (final MapEntry(key: pageId, value: list) in marks.entries) {
    for (final mark in list) {
      final x = mark.box.left + mark.box.width / 2;
      final y = mark.box.top + mark.box.height / 2;
      final step = steps
          .where(
            (s) => s.zones.any(
              (z) =>
                  z.pageId == pageId &&
                  x >= z.left &&
                  x <= z.left + z.width &&
                  y >= z.top &&
                  y <= z.top + z.height,
            ),
          )
          .firstOrNull;
      final swatchId = swatchOf[mark.code];
      if (step == null || swatchId == null) continue;
      final reference = mark.part == null
          ? null
          : normalizePartReference(mark.part!);
      final part = known[reference];
      final uncertain =
          reference == null ||
          mark.ambiguous ||
          (part?.isUnused ?? false) ||
          (hasPlan && part == null);
      proposed.add((
        stepId: step.step.id,
        pageId: pageId,
        swatchId: swatchId,
        part: reference,
        x: x,
        y: y,
        uncertain: uncertain,
      ));
    }
  }
  return proposed;
}
