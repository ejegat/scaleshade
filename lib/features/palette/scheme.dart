/// The colours of a kit as they are to be painted (spec 9 §5, required by
/// brick 8): one function, [resolveScheme], for every screen that shows a
/// colour, the stock check, the review and the shopping list.
///
/// The original scheme is the kit's chosen scheme (A/B/C) and the colours
/// common to all schemes. A variant (brick 9) replaces some of them and
/// touches up some parts. Each colour is compared with the stock by
/// `reviewSwatch`. The placements, marks and decals of the scheme shown are
/// in [resolvedPartsProvider] and the providers next to it.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../kits/kit_repository.dart';
import '../placements/decal_repository.dart';
import '../placements/placement_repository.dart';
import '../variants/variant_data.dart';
import '../variants/variant_repository.dart';
import 'palette_repository.dart';
import 'palette_review.dart';

/// The colours of the active scheme of a kit, compared with the stock.
class ResolvedScheme {
  ResolvedScheme({
    required this.kit,
    required this.scheme,
    required this.schemes,
    required this.reviews,
    required this.colours,
    required this.all,
  });

  final Kit kit;

  /// The scheme shown (A/B/C): the kit's, or the first one when none is
  /// chosen; null when the manual has a single scheme.
  final String? scheme;

  /// Every scheme of the palette, plus the kit's choice, sorted.
  final List<String> schemes;

  /// One per colour of the scheme shown, in swatch number order.
  final List<SwatchReview> reviews;

  /// How the kit's placements, marks and decals read in this scheme.
  final SchemeColours colours;

  /// Every colour of the kit and of the variant, shown or not, by id.
  final Map<int, SwatchReview> all;

  /// Every colour of the original, as it is painted in this scheme: for the
  /// decals painted instead, which keep the original's colours. One that
  /// becomes several reads « XF-7 ou XF-8 », with no paint.
  late final Map<int, SwatchReview> byOriginal = {
    for (final id in all.keys)
      if (id > 0)
        id: ?switch (colours.targetsOf(id)) {
          [final target] => all[target],
          final targets => SwatchReview(
            swatch: all[id]!.swatch.copyWith(
              manualCode: [for (final t in targets) ?all[t]?.swatch.manualCode]
                  .join(' ou '),
            ),
            manualPaint: null,
            paint: null,
            status: SwatchStatus.missing,
          ),
        },
  };

  /// The variant shown; null for the original.
  SchemeVariant? get variant => colours.data?.variant;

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
/// is the one of [variants] to show (brick 9); null, or one that is gone, is
/// the original scheme.
ResolvedScheme resolveScheme({
  required Kit kit,
  required List<PaletteSwatch> swatches,
  required Map<int, CatalogEntry> catalog,
  required MatchIndex matches,
  List<VariantData> variants = const [],
  int? variantId,
}) {
  final data = variants.where((v) => v.id == variantId).firstOrNull;
  final schemes = schemesOf(swatches, kit.scheme);
  final wanted = data?.variant.baseScheme ?? kit.scheme;
  final scheme = schemes.contains(wanted) ? wanted : schemes.firstOrNull;
  final colours = SchemeColours(
    swatches: swatches,
    data: data,
    variants: variants,
  );
  final original = swatchesOfScheme(swatches, scheme);
  // The colours of the scheme, replaced or not, then what touch-ups add.
  final used = {
    for (final s in original) ...colours.targetsOf(s.id),
    ...colours.retouchColours,
  };
  final all = {
    for (final s in colours.swatches) s.id: reviewSwatch(s, catalog, matches),
  };
  final reviews = [for (final id in used) ?all[id]]
    ..sort((a, b) => compareSwatches(a.swatch, b.swatch));
  return ResolvedScheme(
    kit: kit,
    scheme: scheme,
    schemes: schemes,
    reviews: reviews,
    colours: colours,
    all: all,
  );
}

/// A scheme of a kit, whichever is active: a variant, or the original with
/// a null variant id.
typedef SchemeKey = ({int kitId, int? variantId});

/// The active scheme of a kit, kept up to date; null while loading or when
/// the kit is gone. Screens watch it (never read its future, see CLAUDE.md).
final resolvedSchemeProvider = Provider.family<ResolvedScheme?, int>((
  ref,
  kitId,
) {
  final kit = ref.watch(_kitProvider(kitId));
  if (kit == null) return null;
  return ref.watch(
    schemeProvider((kitId: kitId, variantId: kit.activeVariantId)),
  );
});

final _kitProvider = Provider.family<Kit?, int>(
  (ref, kitId) =>
      ref.watch(kitsProvider).value?.where((k) => k.id == kitId).firstOrNull,
);

/// [resolvedSchemeProvider] for any scheme of the kit: the screens that
/// prepare a variant.
final schemeProvider = Provider.family<ResolvedScheme?, SchemeKey>((ref, key) {
  final kit = ref.watch(_kitProvider(key.kitId));
  final swatches = ref.watch(swatchesProvider(key.kitId)).value;
  final variants = ref.watch(variantsProvider(key.kitId)).value;
  final catalog = ref.watch(catalogProvider).value;
  final matches = ref.watch(matchesProvider).value;
  if (kit == null ||
      swatches == null ||
      variants == null ||
      catalog == null ||
      matches == null) {
    return null;
  }
  return resolveScheme(
    kit: kit,
    swatches: swatches,
    catalog: {for (final e in catalog) e.paint.id: e},
    matches: matches,
    variants: variants,
    variantId: key.variantId,
  );
});

/// « schéma Désert », the discreet reminder of the variant being built at the
/// top of the screens; null for the original.
final activeSchemeNoteProvider = Provider.family<String?, int>((ref, kitId) {
  final variant = ref.watch(resolvedSchemeProvider(kitId))?.variant;
  return variant == null ? null : 'schéma « ${variant.name} »';
});

/// The placed parts of a kit with the colours of its active scheme; null
/// while loading.
final resolvedPartsProvider = Provider.family<List<PlacedPart>?, int>((
  ref,
  kitId,
) {
  final colours = ref.watch(resolvedSchemeProvider(kitId))?.colours;
  final placed = ref.watch(placedPartsProvider(kitId)).value;
  return placed == null ? null : colours?.partsOf(placed);
});

/// Every colour of [resolvedPartsProvider], one entry each.
final resolvedPlacementsProvider = Provider.family<List<PlacedSwatch>?, int>(
  (ref, kitId) => ref
      .watch(resolvedPartsProvider(kitId))
      ?.expand((p) => p.swatches)
      .toList(),
);

/// The colour marks of a kit in its active scheme; null while loading.
final resolvedMarksProvider = Provider.family<List<ColourMark>?, int>((
  ref,
  kitId,
) {
  final colours = ref.watch(resolvedSchemeProvider(kitId))?.colours;
  final marks = ref.watch(colourMarksProvider(kitId)).value;
  final placed = ref.watch(placedPartsProvider(kitId)).value;
  return marks == null || placed == null
      ? null
      : colours?.marksOf(marks, placed);
});

/// The decals laid in the active scheme of a kit (every A/B/C scheme, as
/// `placedDecalsProvider`); null while loading.
final resolvedDecalsProvider = Provider.family<List<PlacedDecal>?, int>((
  ref,
  kitId,
) {
  final colours = ref.watch(resolvedSchemeProvider(kitId))?.colours;
  final decals = ref.watch(placedDecalsProvider(kitId)).value;
  return decals == null ? null : colours?.decalsOf(decals);
});

/// Compares any colour with the stock, as [resolveScheme] does.
final reviewerProvider = Provider<SwatchReview Function(PaletteSwatch swatch)>((
  ref,
) {
  final catalog = {
    for (final e in ref.watch(catalogProvider).value ?? const <CatalogEntry>[])
      e.paint.id: e,
  };
  final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
  return (swatch) => reviewSwatch(swatch, catalog, matches);
});
