/// What a kit needs (brick 8.2, spec parcours 4): the paints of its active
/// scheme, as the palette chose or proposed them (`resolveScheme`), and what
/// Eric added by hand. Computed, never stored: it follows the palette and
/// the stock. The shopping list (8.3) is these needs minus the stock.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/text_search.dart';
import '../catalog/catalog_repository.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/decal_repository.dart';
import '../placements/placement_repository.dart';
import '../reading/flag_table.dart' show isCoatsCode, isMixCode;
import '../steps/marking_steps.dart';
import '../steps/step_repository.dart' show stepsProvider;
import '../stock/consumable_kinds.dart';
import '../stock/stock_repository.dart';
import 'needs_repository.dart';

/// One thing the kit needs: a catalogue paint, a consumable, or a generic
/// decal supply ([kind]: any consumable of the kind will do).
class NeedLine {
  NeedLine({this.paint, this.label, this.stock, this.kind});

  /// The paint; null for a consumable.
  final CatalogEntry? paint;

  /// The consumable's name, as Eric typed it; null for a paint.
  final String? label;

  /// What Eric has of it; null when it is not in the stock. For a generic
  /// supply, the consumable of the kind that meets it.
  final StockItem? stock;

  /// A generic decal supply (brick 10d): gloss varnish, matt varnish or
  /// softener, met by any product of the kind; null otherwise.
  final ConsumableKind? kind;

  /// Palette colours painted with it, in number order.
  final List<SwatchReview> colours = [];

  /// Added by hand for this kit.
  final List<KitExtraNeed> extras = [];

  /// Parts to paint with it (placed parts of its colours).
  int parts = 0;

  bool get isConsumable => paint == null;

  /// Not a pot to paint with: to buy (8.3).
  bool get toBuy => !hasPot(stock);

  /// "Tamiya XF-1" or the consumable's name.
  String get title => paint?.label ?? label ?? '';

  /// Codes of the manual this paint stands in for ("XF-1"), when the
  /// palette took an equivalent or Eric's choice.
  List<String> get insteadOf => {
    for (final c in colours)
      if (c.manualPaint case final manual?
          when manual.paint.id != paint?.paint.id)
        manual.paint.code,
  }.toList();
}

/// The needs of a kit, in the sections of the « Besoins » tab.
class KitNeeds {
  const KitNeeds({
    required this.fromManual,
    required this.added,
    required this.mixes,
    required this.unlinked,
    this.supplies = const [],
  });

  /// Paints of the palette, with the needs added for the same paint.
  final List<NeedLine> fromManual;

  /// Added by hand, not in the palette: paints and consumables.
  final List<NeedLine> added;

  /// Mixes and coats ("302 + 378 (50/50)"), for information: never counted
  /// as missing.
  final List<SwatchReview> mixes;

  /// Colours whose code is not linked to the catalogue.
  final List<SwatchReview> unlinked;

  /// Generic decal supplies (brick 10d), see [decalSuppliesNeeded]: gloss
  /// varnish, matt varnish, softener.
  final List<NeedLine> supplies;

  List<NeedLine> get all => [...fromManual, ...added, ...supplies];

  /// Decal supplies with no product of their kind in stock.
  List<ConsumableKind> get missingSupplies => [
    for (final s in supplies)
      if (s.toBuy) s.kind!,
  ];

  int get toBuy => all.where((l) => l.toBuy).length;
}

/// Computes the needs of a kit from its resolved scheme, the needs added
/// by hand, the catalogue (with stock), the stock's consumables and its
/// placed parts, plus its [decalSupplies].
KitNeeds kitNeeds({
  required ResolvedScheme scheme,
  required List<KitExtraNeed> extras,
  required Map<int, CatalogEntry> catalog,
  required List<StockItem> consumables,
  required List<PlacedPart> placed,
  List<ConsumableKind> decalSupplies = const [],
}) {
  final partsOfSwatch = <int, Set<int>>{};
  for (final p in placed) {
    for (final c in p.colours) {
      partsOfSwatch.putIfAbsent(c.swatchId, () => {}).add(p.part.id);
    }
  }

  final byPaint = <int, NeedLine>{};
  final mixes = <SwatchReview>[];
  final unlinked = <SwatchReview>[];
  for (final review in scheme.reviews) {
    final paint = review.paint;
    if (paint == null) {
      // Codes are stored in capitals: "99 PUIS 731".
      final code = review.swatch.manualCode.toLowerCase();
      (isMixCode(code) || isCoatsCode(code) ? mixes : unlinked).add(review);
      continue;
    }
    byPaint
        .putIfAbsent(
          paint.paint.id,
          () => NeedLine(paint: paint, stock: paint.stock),
        )
        .colours
        .add(review);
  }
  final fromManual = byPaint.values.toList();
  for (final line in fromManual) {
    line.parts = {for (final c in line.colours) ...?partsOfSwatch[c.swatch.id]}
        .length;
  }

  final added = <NeedLine>[];
  final byLabel = <String, NeedLine>{};
  for (final extra in extras) {
    if (extra.paintId case final paintId?) {
      final line = byPaint[paintId];
      if (line != null) {
        line.extras.add(extra);
        continue;
      }
      final entry = catalog[paintId];
      if (entry == null) continue;
      final own = NeedLine(paint: entry, stock: entry.stock);
      byPaint[paintId] = own;
      added.add(own..extras.add(extra));
    } else if (extra.label case final label? when label.trim().isNotEmpty) {
      final key = searchKey(label);
      final line = byLabel.putIfAbsent(
        key,
        () => NeedLine(
          label: label.trim(),
          stock: consumables
              .where((s) => s.label != null && searchKey(s.label!) == key)
              .firstOrNull,
        ),
      );
      if (line.extras.isEmpty) added.add(line);
      line.extras.add(extra);
    }
  }
  return KitNeeds(
    fromManual: fromManual,
    added: added,
    mixes: mixes,
    unlinked: unlinked,
    supplies: [
      for (final kind in decalSupplies)
        NeedLine(
          label: kind.genericLabel,
          kind: kind,
          stock: supplyOf(kind, consumables),
        ),
    ],
  );
}

/// Decal supplies still of use (lot 15), for the decals of [scheme] and of
/// all schemes; a linked marker is laid with its step. Gloss varnish and
/// softener while a decal is left to lay; matt varnish, which comes after
/// the decals, until their step or final marking ([doneSteps]) is finished
/// too, unless they were all ignored.
List<ConsumableKind> decalSuppliesNeeded({
  required List<PlacedDecal> decals,
  required String? scheme,
  required Set<int> doneSteps,
}) {
  final own = [
    for (final d in decals)
      if (!d.linked &&
          (scheme == null ||
              d.placement.scheme == null ||
              d.placement.scheme == scheme))
        d,
  ];
  final toLay = own.any((d) => !d.done);
  final toVarnish = own.any(
    (d) =>
        d.outcome != DecalDamageOutcome.ignored &&
        !doneSteps.contains(d.placement.stepId),
  );
  return [
    for (final kind in decalSupplyKinds)
      if (toLay || (toVarnish && kind == ConsumableKind.mattVarnish)) kind,
  ];
}

/// The needs of a kit, kept up to date; null while loading.
final kitNeedsProvider = Provider.family<KitNeeds?, int>((ref, kitId) {
  final scheme = ref.watch(resolvedSchemeProvider(kitId));
  final extras = ref.watch(extraNeedsProvider(kitId)).value;
  final catalog = ref.watch(catalogProvider).value;
  final stock = ref.watch(stockProvider).value;
  final placed = ref.watch(placedPartsProvider(kitId)).value;
  final decals = ref.watch(placedDecalsProvider(kitId)).value;
  final steps = ref.watch(stepsProvider(kitId)).value;
  final markings = ref.watch(markingStepsProvider(kitId)).value;
  if (scheme == null ||
      extras == null ||
      catalog == null ||
      stock == null ||
      placed == null ||
      decals == null ||
      steps == null ||
      markings == null) {
    return null;
  }
  return kitNeeds(
    scheme: scheme,
    extras: extras,
    catalog: {for (final e in catalog) e.paint.id: e},
    consumables: [
      for (final line in stock)
        if (line.isConsumable) line.item,
    ],
    placed: placed,
    decalSupplies: decalSuppliesNeeded(
      decals: decals,
      scheme: scheme.scheme,
      doneSteps: {
        for (final s in [...steps, ...markings])
          if (s.step.isDone) s.step.id,
      },
    ),
  );
});
