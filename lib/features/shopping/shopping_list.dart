/// The shopping list as shared (screen 12): lines grouped by brand, and the
/// equivalents to buy instead. Pure Dart: nothing here is stored.
library;

import '../../core/database/app_database.dart';
import '../../core/export/markdown.dart';
import '../../core/utils/color_distance.dart';
import '../../core/utils/plural.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import 'purchase_list.dart';

/// The lines of one brand, or the consumables.
typedef BrandLines = ({String name, List<PurchaseLine> lines});

/// Lines grouped by brand (brands by name, paints in catalogue order),
/// consumables last.
List<BrandLines> byBrand(List<PurchaseLine> lines) {
  final groups = <String, BrandLines>{};
  final consumables = <PurchaseLine>[];
  for (final line in lines) {
    if (line.paint case final paint?) {
      groups
          .putIfAbsent(
            paint.brand.name,
            () => (name: paint.brand.name, lines: []),
          )
          .lines
          .add(line);
    } else {
      consumables.add(line);
    }
  }
  final list = groups.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  for (final g in list) {
    g.lines.sort(compareLines);
  }
  return [
    ...list,
    if (consumables.isNotEmpty)
      (name: 'Consommables', lines: consumables..sort(compareLines)),
  ];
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
  List<Alternative> Function(PurchaseLine) alternatives,
  DateTime date,
) {
  final count = [for (final g in groups) ...g.lines].length;
  final out = StringBuffer()
    ..writeln('# Liste d’achats')
    ..writeln()
    ..writeln('ScaleShade · ${frenchDate(date)} · ${plural(count, 'article')}');
  for (final g in groups) {
    out
      ..writeln()
      ..writeln('## ${mdEscape(g.name)}')
      ..writeln();
    for (final line in g.lines) {
      final paint = line.paint?.paint;
      out.writeln(
        paint == null
            ? '- [ ] **${mdEscape(line.title)}**'
            : '- [ ] **${mdEscape(paint.code)}** ${mdEscape(paint.name)}',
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
