import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../shopping/purchase_list.dart';
import '../steps/step_links.dart';
import '../steps/step_repository.dart';
import 'kit_progress.dart';

/// Progress of a kit: steps, step references, placements, colour marks and
/// palette, kept up to date; the paints to buy come from the active scheme
/// (`resolveScheme`, lot 12).
final kitProgressProvider = Provider.family<KitProgress, int>((ref, kitId) {
  final scheme = ref.watch(resolvedSchemeProvider(kitId));
  return KitProgress(
    toBuy: (swatchId) => scheme?.byId[swatchId]?.toBuy ?? false,
    steps: ref.watch(stepsProvider(kitId)).value ?? const [],
    placements: ref.watch(resolvedPlacementsProvider(kitId)) ?? const [],
    swatches: scheme?.colours.swatches ?? const [],
    marks: ref.watch(resolvedMarksProvider(kitId)) ?? const [],
    parts: ref.watch(resolvedPartsProvider(kitId)),
    links: ref.watch(stepLinksProvider(kitId)).value ?? const [],
  );
});

/// Everything the plan of sessions reads is there: half-loaded data would
/// show a wrong plan and choose the wrong session (lot 17b).
bool sessionsReady(WidgetRef ref, int kitId) =>
    ref.watch(resolvedPlacementsProvider(kitId)) != null &&
    ref.watch(resolvedMarksProvider(kitId)) != null &&
    ref.watch(stepLinksProvider(kitId)).hasValue;

/// Every swatch of a kit and its active variant compared with the stock, by swatch id: the paint
/// used for "Pot ouvert" / "Pot terminé" and the colour drawn.
final swatchReviewsProvider = Provider.family<Map<int, SwatchReview>, int>(
  (ref, kitId) => ref.watch(resolvedSchemeProvider(kitId))?.all ?? const {},
);

/// A paint to buy of the kit's active scheme already in « Commandé »
/// (« à la place » too, lot 12).
bool Function(int swatchId) orderedPaints(WidgetRef ref, int kitId) {
  final scheme = ref.watch(resolvedSchemeProvider(kitId));
  final list = ref.watch(purchaseListProvider);
  return (swatchId) {
    final paint = scheme?.byId[swatchId]?.paint;
    return paint != null &&
        (list?.lineOfPaint(paint.paint.id)?.isOrdered ?? false);
  };
}
