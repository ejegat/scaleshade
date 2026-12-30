/// Words of the planning, computed from the progress (lot 15).
library;

import '../palette/palette_review.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/assembly_tree.dart';
import 'kit_progress.dart';
import '../../core/utils/paint_name.dart';

/// « 6–8 », or « 11 » for a one-step sub-assembly.
String subassemblySpan(KitProgress progress, Subassembly sub) {
  final numbers = [for (final id in sub.steps) progress.numberOf(id)]..sort();
  return numbers.length == 1
      ? '${numbers.single}'
      : '${numbers.first}–${numbers.last}';
}

/// « repris à l'étape 9 », « repris aux étapes 21 et 22 ».
String takenText(KitProgress progress, Subassembly sub) {
  final numbers = [for (final t in sub.takers) '${progress.numberOf(t)}'];
  return numbers.length == 1
      ? 'repris à l’étape ${numbers.single}'
      : 'repris aux étapes ${frenchList(numbers)}';
}

/// « 4 étapes et le marquage final »: what carries decals.
String decalsText(KitProgress progress, Set<int> withDecals) {
  final steps = withDecals.where((id) => progress.stepOf(id) != null).length;
  return [
    if (steps > 0) steps == 1 ? '1 étape' : '$steps étapes',
    if (steps < withDecals.length) 'marquage final',
  ].join(' et ');
}

/// « H12 noir brillant »: the manual code and the paint's name.
String colourName(SwatchReview? review) {
  if (review == null) return '?';
  final paint = review.paint;
  return paint == null
      ? review.swatch.manualCode
      : joinShown([
          review.swatch.manualCode,
          paintNameAfterCode(review.swatch.manualCode, paint.paint.name),
        ]);
}
