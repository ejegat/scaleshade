/// The shopping list as shown and shared (screens 11 and 12): lines with
/// their paint and origin, grouped by brand, and the equivalents to buy
/// instead. Pure Dart: nothing here is stored.
library;

import '../../core/database/app_database.dart';
import '../../core/export/markdown.dart';
import '../../core/utils/color_distance.dart';
import '../../core/utils/plural.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';

/// A line of the list with what it refers to.
class ShoppingLine {
  const ShoppingLine({
    required this.item,
    required this.entry,
    this.replaces,
    this.kit,
  });

  final ShoppingItem item;

  /// The paint to buy, with its brand and stock.
  final CatalogEntry entry;

  /// The paint first asked for, replaced by "Je ne trouve pas".
  final CatalogEntry? replaces;

  /// The kit whose review asked for it.
  final Kit? kit;

  /// Why the line is there: "Bilan · Audi R8", "Racheter · stock à 0"…
  String get origin {
    final why = switch (item.origin) {
      ShoppingOrigin.review =>
        kit == null ? 'Bilan d’une maquette' : 'Bilan · ${kit!.name}',
      ShoppingOrigin.restock =>
        (entry.stock?.potCount ?? 0) == 0
            ? 'Racheter · stock à 0'
            : 'Couleur habituelle · plus de pot d’avance',
      ShoppingOrigin.manual => 'Ajout manuel',
    };
    return replaces == null ? why : '$why · remplace ${replaces!.label}';
  }
}

/// The lines of [items] whose paint is in the catalogue.
List<ShoppingLine> shoppingLines(
  List<ShoppingItem> items,
  Map<int, CatalogEntry> catalog,
  Map<int, Kit> kits,
) => [
  for (final item in items)
    if (catalog[item.paintId] case final entry?)
      ShoppingLine(
        item: item,
        entry: entry,
        replaces: catalog[item.replacesPaintId],
        kit: kits[item.kitId],
      ),
];

/// The lines of one brand.
typedef BrandLines = ({Brand brand, List<ShoppingLine> lines});

/// Lines grouped by brand (brands by name, paints in catalogue order).
List<BrandLines> byBrand(List<ShoppingLine> lines) {
  final groups = <int, BrandLines>{};
  for (final line in lines) {
    groups
        .putIfAbsent(
          line.entry.brand.id,
          () => (brand: line.entry.brand, lines: []),
        )
        .lines
        .add(line);
  }
  final list = groups.values.toList()
    ..sort((a, b) => a.brand.name.compareTo(b.brand.name));
  for (final g in list) {
    g.lines.sort((a, b) => compareEntries(a.entry, b.entry));
  }
  return list;
}

/// A paint to buy instead: a known match with its [confidence], or a paint
/// of a similar shade when [confidence] is null (a hint only: catalogue
/// colours are approximate previews).
typedef Alternative = ({CatalogEntry entry, MatchConfidence? confidence});

/// "proche", or "teinte voisine" for a shade only.
String alternativeLabel(Alternative a) =>
    a.confidence?.label ?? 'teinte voisine';

/// What to buy instead of [wanted], in other brands ([brandIds] when given):
/// Eric's matches first, best confidence first, then for each brand the
/// [nearPerBrand] paints of the closest shade within [maxDistance].
List<Alternative> alternativesFor(
  CatalogEntry wanted, {
  required List<CatalogEntry> catalog,
  required MatchIndex matches,
  Set<int>? brandIds,
  int nearPerBrand = 2,
  double maxDistance = 20,
}) {
  bool brandOk(CatalogEntry e) =>
      e.brand.id != wanted.brand.id &&
      (brandIds == null || brandIds.contains(e.brand.id));
  final byId = {for (final e in catalog) e.paint.id: e};
  final result = <Alternative>[
    for (final m in matches.of(wanted.paint.id))
      if (byId[m.paintId] case final entry? when brandOk(entry))
        (entry: entry, confidence: m.confidence),
  ];
  final taken = {wanted.paint.id, for (final a in result) a.entry.paint.id};
  final near = <int, List<({CatalogEntry entry, double distance})>>{};
  for (final e in catalog) {
    if (!brandOk(e) || taken.contains(e.paint.id)) continue;
    final distance = colorDistance(wanted.paint.color, e.paint.color);
    if (distance > maxDistance) continue;
    near.putIfAbsent(e.brand.id, () => []).add((entry: e, distance: distance));
  }
  final shades = [
    for (final list in near.values)
      ...(list..sort((a, b) => a.distance.compareTo(b.distance))).take(
        nearPerBrand,
      ),
  ]..sort((a, b) => a.distance.compareTo(b.distance));
  return [
    ...result,
    for (final s in shades) (entry: s.entry, confidence: null),
  ];
}

/// "06/12/2026".
String frenchDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';

/// The list sent to the phone, in Markdown: one check box per line, by
/// brand, with the equivalents to look for when the shop does not have it.
String shoppingMarkdown(
  List<BrandLines> groups,
  List<Alternative> Function(ShoppingLine) alternatives,
  DateTime date,
) {
  final pots = [
    for (final g in groups)
      for (final l in g.lines) l.item.potCount,
  ].fold(0, (a, b) => a + b);
  final out = StringBuffer()
    ..writeln('# Liste d’achats')
    ..writeln()
    ..writeln('ScaleShade · ${frenchDate(date)} · ${plural(pots, 'pot')}');
  for (final g in groups) {
    out
      ..writeln()
      ..writeln('## ${mdEscape(g.brand.name)}')
      ..writeln();
    for (final line in g.lines) {
      final paint = line.entry.paint;
      out.writeln(
        '- [ ] **${mdEscape(paint.code)}** ${mdEscape(paint.name)} · '
        '${plural(line.item.potCount, 'pot')}',
      );
      final instead = alternatives(line);
      if (instead.isNotEmpty) {
        out.writeln(
          '  - Si introuvable : ${[for (final a in instead) '${mdEscape(a.entry.label)} (${alternativeLabel(a)})'].join(', ')}',
        );
      }
    }
  }
  out
    ..writeln()
    ..writeln('_Équivalents indicatifs : vérifiez la teinte en rayon._');
  return out.toString();
}
