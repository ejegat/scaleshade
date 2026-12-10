/// Compares a kit's palette with the stock (spec: "Palette" and "Bilan").
///
/// Nothing here is stored: the status of each colour is computed from the
/// swatch, the catalogue, the stock and the matches, so it follows the stock
/// as pots come and go.
library;

import '../../core/database/app_database.dart';
import '../../core/utils/color_distance.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../reading/flag_table.dart' show isCoatsCode, isMixCode;
import '../stock/pot_count.dart';

/// Result of the comparison for one colour.
enum SwatchStatus {
  /// The very reference of the manual is in stock.
  inStock,

  /// An equivalent paint is in stock (see [SwatchReview.confidence]).
  equivalent,

  /// Eric's own choice (a variant), in stock, with no known match.
  myChoice,

  /// Nothing in stock: to buy.
  missing,
}

/// A palette colour compared with the stock.
class SwatchReview {
  const SwatchReview({
    required this.swatch,
    required this.manualPaint,
    required this.paint,
    required this.status,
    this.confidence,
  });

  final PaletteSwatch swatch;

  /// Paint the manual calls for; null when its code is not in the catalogue.
  final CatalogEntry? manualPaint;

  /// Paint used for this colour, or the one to buy when [status] is
  /// [SwatchStatus.missing]. Null when there is nothing to propose.
  final CatalogEntry? paint;

  final SwatchStatus status;

  /// Confidence of the match, for [SwatchStatus.equivalent].
  final MatchConfidence? confidence;

  /// True when Eric picked the paint himself.
  bool get isChosen => swatch.paintId != null;

  /// Nothing in stock and a catalogue paint to buy (ergonomics lot 12).
  /// Never true for a mix, two coats or a code without a catalogue paint:
  /// they have no [paint] (« Mélanges jamais comptés manquants »).
  bool get toBuy => status == SwatchStatus.missing && paint != null;

  /// A code the catalogue does not know (« C215 »), neither a mix nor two
  /// coats: to link to the catalogue, not to buy (lot 12).
  bool get isUnlinkedCode {
    if (paint != null) return false;
    // Codes are stored in capitals: "99 PUIS 731".
    final code = swatch.manualCode.toLowerCase();
    return !isMixCode(code) && !isCoatsCode(code);
  }

  /// Colour shown on the swatch: the paint used, or the manual's one.
  int? get color => (paint ?? manualPaint)?.paint.color;
}

/// True when Eric has a pot of this paint to paint with (not empty).
bool isOwned(CatalogEntry? entry) => hasPot(entry?.stock);

/// Compares one swatch with the stock.
///
/// Without a choice of Eric's, the proposal is: the manual's reference if in
/// stock, otherwise the best equivalent in stock, otherwise "missing".
SwatchReview reviewSwatch(
  PaletteSwatch swatch,
  Map<int, CatalogEntry> catalog,
  MatchIndex matches,
) {
  final manual = catalog[swatch.manualPaintId];
  final chosen = catalog[swatch.paintId];

  SwatchReview result(
    CatalogEntry? paint,
    SwatchStatus status, [
    MatchConfidence? confidence,
  ]) => SwatchReview(
    swatch: swatch,
    manualPaint: manual,
    paint: paint,
    status: status,
    confidence: confidence,
  );

  if (chosen != null) {
    if (!isOwned(chosen)) return result(chosen, SwatchStatus.missing);
    if (chosen.paint.id == manual?.paint.id) {
      return result(chosen, SwatchStatus.inStock);
    }
    final confidence = manual == null
        ? null
        : matches.between(manual.paint.id, chosen.paint.id);
    return confidence == null
        ? result(chosen, SwatchStatus.myChoice)
        : result(chosen, SwatchStatus.equivalent, confidence);
  }

  if (manual == null) return result(null, SwatchStatus.missing);
  if (isOwned(manual)) return result(manual, SwatchStatus.inStock);

  final owned = [
    for (final e in matches.of(manual.paint.id))
      if (catalog[e.paintId] case final entry? when isOwned(entry))
        (entry: entry, confidence: e.confidence),
  ];
  if (owned.isEmpty) return result(manual, SwatchStatus.missing);
  // Best confidence first, then an opened pot before a new one.
  owned.sort((a, b) {
    final byConfidence = a.confidence.rank.compareTo(b.confidence.rank);
    if (byConfidence != 0) return byConfidence;
    int opened(CatalogEntry e) => e.stock!.openedCount > 0 ? 0 : 1;
    final byState = opened(a.entry).compareTo(opened(b.entry));
    return byState != 0 ? byState : compareEntries(a.entry, b.entry);
  });
  final best = owned.first;
  return result(best.entry, SwatchStatus.equivalent, best.confidence);
}

/// Colours of the palette shown for [scheme]: the ones common to all
/// schemes plus the scheme's own.
List<PaletteSwatch> swatchesOfScheme(
  List<PaletteSwatch> swatches,
  String? scheme,
) {
  return [
    for (final s in swatches)
      if (s.scheme == null || s.scheme == scheme) s,
  ];
}

/// Schemes used by the palette, plus the one chosen for the kit, sorted.
List<String> schemesOf(List<PaletteSwatch> swatches, String? chosen) {
  return {for (final s in swatches) ?s.scheme, ?chosen}.toList()..sort();
}

/// Summary of the review: "12 couleurs : 8 en stock, 2 équivalents…".
class PaletteSummary {
  PaletteSummary(this.reviews);

  final List<SwatchReview> reviews;

  int get total => reviews.length;
  int count(SwatchStatus status) =>
      reviews.where((r) => r.status == status).length;

  /// Paints to buy for the missing colours, once each.
  List<CatalogEntry> get toBuy {
    final seen = <int>{};
    return [
      for (final r in reviews)
        if (r.status == SwatchStatus.missing && r.paint != null)
          if (seen.add(r.paint!.paint.id)) r.paint!,
    ];
  }

  /// Missing colours with no paint to propose (code not in the catalogue).
  int get missingWithoutPaint => reviews
      .where((r) => r.status == SwatchStatus.missing && r.paint == null)
      .length;
}

/// Paints in stock whose preview colour is closest to [color], closest
/// first, leaving out [exclude]. Only a hint: preview colours are
/// approximate.
List<CatalogEntry> nearestOwned(
  int color,
  Iterable<CatalogEntry> catalog, {
  Set<int> exclude = const {},
  int limit = 5,
  double maxDistance = 25,
}) {
  final scored = [
    for (final entry in catalog)
      if (isOwned(entry) && !exclude.contains(entry.paint.id))
        (entry: entry, distance: colorDistance(color, entry.paint.color)),
  ]..removeWhere((s) => s.distance > maxDistance);
  scored.sort((a, b) => a.distance.compareTo(b.distance));
  return [for (final s in scored.take(limit)) s.entry];
}
