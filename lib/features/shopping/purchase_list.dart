/// The shopping list (brick 8.3, spec parcours 4): the needs of the kits
/// being prepared or in progress minus the stock, with what only Eric
/// knows (purchase marks: ordered, free articles). Computed, never stored.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/text_search.dart';
import '../catalog/catalog_repository.dart';
import '../kits/kit_repository.dart';
import '../needs/kit_needs.dart';
import '../palette/palette_review.dart';
import '../stock/consumable_kinds.dart';
import '../stock/decal_sheets.dart';
import '../stock/stock_repository.dart';
import 'purchase_repository.dart';

/// What one kit needs an article for.
class PurchaseUse {
  const PurchaseUse({
    required this.kit,
    required this.colours,
    required this.extras,
    required this.parts,
  });

  final Kit kit;

  /// Palette colours painted with it.
  final List<SwatchReview> colours;

  /// Added by hand in the kit's « Besoins » tab.
  final List<KitExtraNeed> extras;

  /// Parts to paint with it.
  final int parts;
}

/// One article of the list: a catalogue paint, a consumable, or a generic
/// decal supply ([kind], « Assouplissant (au choix) »).
class PurchaseLine {
  PurchaseLine({this.paint, this.label, this.stock, this.kind, this.sheet});

  /// The paint; null for a consumable.
  final CatalogEntry? paint;

  /// The consumable's name; null for a paint.
  final String? label;

  /// Its stock entry, at 0 pot ("vide"); null when not in the stock.
  final StockItem? stock;

  /// A generic decal supply: any product of the kind will do.
  final ConsumableKind? kind;

  /// An aftermarket decal sheet bought by hand (brick 10d-2).
  final SheetEntry? sheet;

  /// The kits that need it.
  final List<PurchaseUse> uses = [];

  /// Ordered, or added by hand; null for a line worked out from the needs
  /// only.
  PurchaseMark? mark;

  /// The paint asked for, when this one is ordered in its place.
  CatalogEntry? insteadOf;

  bool get isConsumable => paint == null && sheet == null;

  bool get isOrdered => mark?.orderedAt != null;

  /// Put on the list by hand.
  bool get isFree => mark?.addedByHand ?? false;

  /// "Tamiya XF-1", the consumable's name or the sheet's.
  String get title => paint?.label ?? sheet?.title ?? label ?? '';

  /// Same article, same key: "p:12", "c:apret gris" or "s:4".
  String get key =>
      articleKey(paint?.paint.id, label, sheetId: sheet?.sheet.id);

  bool usedBy(int kitId) => uses.any((u) => u.kit.id == kitId);

  /// Colours whose paint becomes this one at "Reçu" (ordered in place of
  /// another paint).
  List<int> get swatchesToSwitch => [
    if (insteadOf case final wanted?)
      for (final use in uses)
        for (final c in use.colours)
          if (c.paint?.paint.id == wanted.paint.id) c.swatch.id,
  ];
}

/// "p:12" for a paint, "s:4" for a decal sheet, "c:" and the name's search
/// key for a consumable.
String articleKey(int? paintId, String? label, {int? sheetId}) =>
    paintId != null
    ? 'p:$paintId'
    : sheetId != null
    ? 's:$sheetId'
    : 'c:${searchKey(label?.trim() ?? '')}';

/// A colour of a kit whose code is not linked to the catalogue: it cannot
/// be bought until it is.
typedef UnlinkedColour = ({Kit kit, SwatchReview review});

/// The list in its two sections.
class PurchaseList {
  const PurchaseList({
    required this.toBuy,
    required this.ordered,
    required this.unlinked,
  });

  final List<PurchaseLine> toBuy;
  final List<PurchaseLine> ordered;
  final List<UnlinkedColour> unlinked;

  static const empty = PurchaseList(toBuy: [], ordered: [], unlinked: []);

  /// The line of a paint, to buy or ordered (in its place too).
  PurchaseLine? lineOfPaint(int paintId) {
    for (final line in [...toBuy, ...ordered]) {
      if (line.paint?.paint.id == paintId ||
          line.insteadOf?.paint.id == paintId) {
        return line;
      }
    }
    return null;
  }
}

/// Kits whose needs go to the shopping list.
bool isActiveKit(Kit kit) =>
    kit.status == KitStatus.preparing || kit.status == KitStatus.inProgress;

/// Computes the list: the needs of [kits] (active kits with their needs)
/// with no pot in stock, then the [marks] (oldest first): an ordered
/// article moves to « Commandé », with the needs of the paint it replaces;
/// a free article joins « À acheter ».
PurchaseList purchaseList({
  required List<(Kit, KitNeeds)> kits,
  required List<PurchaseMark> marks,
  required Map<int, CatalogEntry> catalog,
  required List<StockItem> consumables,
  Map<int, SheetEntry> sheets = const {},
}) {
  final needed = <String, PurchaseLine>{};
  final unlinked = <UnlinkedColour>[];
  for (final (kit, needs) in kits) {
    for (final need in needs.all) {
      if (!need.toBuy) continue;
      final line = needed.putIfAbsent(
        articleKey(need.paint?.paint.id, need.label),
        () => PurchaseLine(
          paint: need.paint,
          label: need.label,
          stock: need.stock,
          kind: need.kind,
        ),
      );
      line.uses.add(
        PurchaseUse(
          kit: kit,
          colours: need.colours,
          extras: need.extras,
          parts: need.parts,
        ),
      );
    }
    for (final review in needs.unlinked) {
      unlinked.add((kit: kit, review: review));
    }
  }

  StockItem? consumable(String label) {
    final key = searchKey(label);
    return consumables
        .where((s) => s.label != null && searchKey(s.label!) == key)
        .firstOrNull;
  }

  final free = <PurchaseLine>[];
  final ordered = <PurchaseLine>[];
  for (final mark in marks) {
    if (mark.decalSheetId case final sheetId?) {
      final sheet = sheets[sheetId];
      if (sheet == null) continue;
      final line = PurchaseLine(sheet: sheet)..mark = mark;
      (mark.orderedAt != null ? ordered : free).add(line);
      continue;
    }
    final paint = catalog[mark.paintId];
    if (paint == null && (mark.label?.trim() ?? '').isEmpty) continue;
    final kind = paint == null ? genericKindOf(mark.label) : null;
    final line =
        needed.remove(articleKey(paint?.paint.id, mark.label)) ??
        PurchaseLine(
          paint: paint,
          label: paint == null ? mark.label!.trim() : null,
          stock: paint != null
              ? paint.stock
              : kind != null
              ? supplyOf(kind, consumables)
              : consumable(mark.label!),
          kind: kind,
        );
    line.mark = mark;
    if (mark.orderedAt != null) {
      if (catalog[mark.insteadOfPaintId] case final wanted?) {
        line.insteadOf = wanted;
        if (needed.remove('p:${wanted.paint.id}') case final asked?) {
          line.uses.addAll(asked.uses);
        }
      }
      ordered.add(line);
    } else if (line.uses.isNotEmpty || !hasPot(line.stock)) {
      free.add(line);
    }
  }
  return PurchaseList(
    toBuy: [...needed.values, ...free]..sort(compareLines),
    ordered: ordered..sort(compareLines),
    unlinked: unlinked,
  );
}

/// The articles ordered on one day (ergonomics lot 5): one order.
typedef OrderGroup = ({DateTime day, List<PurchaseLine> lines});

/// The [ordered] lines by order day, the latest order first, lines in list
/// order within an order.
List<OrderGroup> byOrderDay(List<PurchaseLine> ordered) {
  final groups = <DateTime, List<PurchaseLine>>{};
  for (final line in ordered) {
    final at = line.mark?.orderedAt;
    if (at == null) continue;
    groups.putIfAbsent(DateTime(at.year, at.month, at.day), () => []).add(line);
  }
  return [
    for (final day in groups.keys.toList()..sort((a, b) => b.compareTo(a)))
      (day: day, lines: groups[day]!..sort(compareLines)),
  ];
}

/// Paints in catalogue order (by brand), then consumables, then decal
/// sheets, by name.
int compareLines(PurchaseLine a, PurchaseLine b) {
  if (a.paint != null && b.paint != null) {
    return compareEntries(a.paint!, b.paint!);
  }
  if (a.paint != null) return -1;
  if (b.paint != null) return 1;
  if ((a.sheet == null) != (b.sheet == null)) return a.sheet == null ? -1 : 1;
  return naturalCompare(searchKey(a.title), searchKey(b.title));
}

/// The shopping list, kept up to date; null while loading.
final purchaseListProvider = Provider<PurchaseList?>((ref) {
  final kits = ref.watch(kitsProvider).value;
  final marks = ref.watch(purchaseMarksProvider).value;
  final catalog = ref.watch(catalogProvider).value;
  final stock = ref.watch(stockProvider).value;
  final sheets = ref.watch(aftermarketSheetsProvider).value;
  if (kits == null ||
      marks == null ||
      catalog == null ||
      stock == null ||
      sheets == null) {
    return null;
  }
  final needs = <(Kit, KitNeeds)>[];
  for (final kit in kits.where(isActiveKit)) {
    final kitNeeds = ref.watch(kitNeedsProvider(kit.id));
    if (kitNeeds == null) return null;
    needs.add((kit, kitNeeds));
  }
  return purchaseList(
    kits: needs,
    marks: marks,
    catalog: {for (final e in catalog) e.paint.id: e},
    consumables: [
      for (final line in stock)
        if (line.isConsumable) line.item,
    ],
    sheets: {for (final s in sheets) s.sheet.id: s},
  );
});
