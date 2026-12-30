import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../palette/palette_repository.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/placement_repository.dart';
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
    placements: ref.watch(placementsProvider(kitId)).value ?? const [],
    swatches: ref.watch(swatchesProvider(kitId)).value ?? const [],
    marks: ref.watch(colourMarksProvider(kitId)).value ?? const [],
    parts: ref.watch(placedPartsProvider(kitId)).value,
    links: ref.watch(stepLinksProvider(kitId)).value ?? const [],
  );
});

/// Every swatch of a kit compared with the stock, by swatch id: the paint
/// used for "Pot ouvert" / "Pot terminé" and the colour drawn.
final swatchReviewsProvider = Provider.family<Map<int, SwatchReview>, int>((
  ref,
  kitId,
) {
  final swatches = ref.watch(swatchesProvider(kitId)).value ?? const [];
  final catalog = ref.watch(catalogProvider).value ?? const [];
  final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
  final byId = {for (final e in catalog) e.paint.id: e};
  return {for (final s in swatches) s.id: reviewSwatch(s, byId, matches)};
});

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
