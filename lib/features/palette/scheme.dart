/// The colours of a kit as they are to be painted (spec 9 §5, required by
/// brick 8): one function, [resolveScheme], for every screen that shows a
/// colour, the stock check, the review and the shopping list.
///
/// Until variants exist (brick 9) it returns the original scheme: the
/// kit's chosen scheme (A/B/C) and the colours common to all schemes, each
/// compared with the stock by `reviewSwatch`. Brick 9 adds the replaced and
/// split colours here, without changing the screens.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../kits/kit_repository.dart';
import 'palette_repository.dart';
import 'palette_review.dart';

/// The colours of the active scheme of a kit, compared with the stock.
class ResolvedScheme {
  ResolvedScheme({
    required this.kit,
    required this.scheme,
    required this.schemes,
    required this.reviews,
  });

  final Kit kit;

  /// The scheme shown (A/B/C): the kit's, or the first one when none is
  /// chosen; null when the manual has a single scheme.
  final String? scheme;

  /// Every scheme of the palette, plus the kit's choice, sorted.
  final List<String> schemes;

  /// One per colour of [scheme], in swatch number order.
  final List<SwatchReview> reviews;

  late final Map<int, SwatchReview> byId = {
    for (final r in reviews) r.swatch.id: r,
  };

  late final PaletteSummary summary = PaletteSummary(reviews);

  /// Colours with nothing in stock to paint them.
  List<SwatchReview> get missing => [
    for (final r in reviews)
      if (r.status == SwatchStatus.missing) r,
  ];
}

/// Resolves the colours of [kit] from its palette [swatches]. [variantId]
/// is the variant to show (brick 9); null, the only value for now, is the
/// original scheme.
ResolvedScheme resolveScheme({
  required Kit kit,
  required List<PaletteSwatch> swatches,
  required Map<int, CatalogEntry> catalog,
  required MatchIndex matches,
  int? variantId,
}) {
  assert(variantId == null, 'Variants come with brick 9');
  final schemes = schemesOf(swatches, kit.scheme);
  final scheme = schemes.contains(kit.scheme)
      ? kit.scheme
      : schemes.firstOrNull;
  final shown = swatchesOfScheme(swatches, scheme)
    ..sort((a, b) => a.number.compareTo(b.number));
  return ResolvedScheme(
    kit: kit,
    scheme: scheme,
    schemes: schemes,
    reviews: [for (final s in shown) reviewSwatch(s, catalog, matches)],
  );
}

/// The active scheme of a kit, kept up to date; null while loading or when
/// the kit is gone. Screens watch it (never read its future, see CLAUDE.md).
final resolvedSchemeProvider = Provider.family<ResolvedScheme?, int>((
  ref,
  kitId,
) {
  final kit = ref
      .watch(kitsProvider)
      .value
      ?.where((k) => k.id == kitId)
      .firstOrNull;
  final swatches = ref.watch(swatchesProvider(kitId)).value;
  final catalog = ref.watch(catalogProvider).value;
  final matches = ref.watch(matchesProvider).value;
  if (kit == null || swatches == null || catalog == null || matches == null) {
    return null;
  }
  return resolveScheme(
    kit: kit,
    swatches: swatches,
    catalog: {for (final e in catalog) e.paint.id: e},
    matches: matches,
  );
});
