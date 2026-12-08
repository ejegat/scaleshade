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
import '../placements/placement_repository.dart';
import '../reading/flag_table.dart' show isCoatsCode, isMixCode;
import '../stock/stock_repository.dart';
import 'needs_repository.dart';

/// One thing the kit needs: a catalogue paint or a consumable.
class NeedLine {
  NeedLine({this.paint, this.label, this.stock});

  /// The paint; null for a consumable.
  final CatalogEntry? paint;

  /// The consumable's name, as Eric typed it; null for a paint.
  final String? label;

  /// What Eric has of it; null when it is not in the stock.
  final StockItem? stock;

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

  List<NeedLine> get all => [...fromManual, ...added];

  int get toBuy => all.where((l) => l.toBuy).length;
}

/// Computes the needs of a kit from its resolved scheme, the needs added
/// by hand, the catalogue (with stock), the stock's consumables and its
/// placed parts.
KitNeeds kitNeeds({
  required ResolvedScheme scheme,
  required List<KitExtraNeed> extras,
  required Map<int, CatalogEntry> catalog,
  required List<StockItem> consumables,
  required List<PlacedPart> placed,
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
  );
}

/// The needs of a kit, kept up to date; null while loading.
final kitNeedsProvider = Provider.family<KitNeeds?, int>((ref, kitId) {
  final scheme = ref.watch(resolvedSchemeProvider(kitId));
  final extras = ref.watch(extraNeedsProvider(kitId)).value;
  final catalog = ref.watch(catalogProvider).value;
  final stock = ref.watch(stockProvider).value;
  final placed = ref.watch(placedPartsProvider(kitId)).value;
  if (scheme == null ||
      extras == null ||
      catalog == null ||
      stock == null ||
      placed == null) {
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
  );
});
