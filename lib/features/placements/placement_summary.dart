/// Texts computed from placements ("À peindre avant cette étape : …").
library;

import '../../core/database/app_database.dart' show PaletteSwatch;
import 'placement_repository.dart';
import '../variants/variant_data.dart' show SwatchLabel, compareSwatches;

/// "A", "A et B", "A, B et C".
String frenchList(List<String> items) {
  if (items.length <= 1) return items.join();
  return '${items.sublist(0, items.length - 1).join(', ')} et ${items.last}';
}

/// What must be painted before a step, from its placements: "B12 et B14 en
/// couleur 2 (XF-62), C3 en couleur 1 (XF-1)". Null when everything is
/// painted or nothing is placed.
String? toPaintBefore(
  Iterable<PlacedSwatch> stepPlacements,
  Map<int, PaletteSwatch> swatches,
) {
  final bySwatch = <PaletteSwatch, Set<String>>{};
  for (final placed in stepPlacements) {
    if (placed.isPainted) continue;
    final swatch = swatches[placed.swatchId];
    if (swatch == null) continue;
    bySwatch.putIfAbsent(swatch, () => {}).add(placed.partLabel);
  }
  if (bySwatch.isEmpty) return null;
  final swatchesInOrder = bySwatch.keys.toList()..sort(compareSwatches);
  return [
    for (final swatch in swatchesInOrder)
      '${frenchList(bySwatch[swatch]!.toList()..sort(comparePartReferences))} '
          'en couleur ${swatch.label} (${swatch.manualCode})',
  ].join(', ');
}
