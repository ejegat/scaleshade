/// The shopping list as shared (screen 12): lines grouped by brand, and the
/// equivalents to buy instead. Pure Dart: nothing here is stored.
library;

import '../../core/database/app_database.dart';
import '../../core/export/export_document.dart';
import '../../core/utils/color_distance.dart';
import '../../core/utils/plural.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../stock/consumable_kinds.dart';
import '../stock/decal_sheets.dart';
import 'purchase_list.dart';
import '../../core/utils/paint_name.dart';
import '../variants/variant_data.dart' show SwatchLabel;

/// The lines of one brand, or the consumables.
typedef BrandLines = ({String name, List<PurchaseLine> lines});

/// Lines grouped by brand (brands by name, paints in catalogue order),
/// then consumables, then decal sheets.
List<BrandLines> byBrand(List<PurchaseLine> lines) {
  final groups = <String, BrandLines>{};
  final consumables = <PurchaseLine>[];
  final sheets = <PurchaseLine>[];
  for (final line in lines) {
    if (line.sheet != null) {
      sheets.add(line);
    } else if (line.paint case final paint?) {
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
    if (sheets.isNotEmpty)
      (name: 'Décalques', lines: sheets..sort(compareLines)),
  ];
}

/// Over the code of a line: the paint's brand, « Consommable » or
/// « Planche de décalques ».
String lineBrand(PurchaseLine line) =>
    line.paint?.brand.name ??
    (line.sheet != null ? 'Planche de décalques' : 'Consommable');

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

/// « Pour les décalques du Spitfire, de l'Audi R8. N'importe quel produit
/// de ce type suffit : Micro Sol, Mr. Mark Softer… »
String supplyDetails(PurchaseLine line) {
  final kits = [for (final u in line.uses) u.kit.name];
  return [
    if (kits.isNotEmpty) 'Pour les décalques : ${kits.join(', ')}.',
    'N’importe quel produit de ce type suffit : ${line.kind!.examples}',
  ].join(' ');
}

/// "Audi R8 : couleurs 3, 7, 4 pièces".
String useDetails(PurchaseUse use) {
  final numbers = [for (final c in use.colours) c.swatch.label];
  final notes = [
    for (final e in use.extras)
      e.note == null ? 'ajouté' : 'ajouté : ${e.note}',
  ];
  final details = [
    if (numbers.isNotEmpty)
      '${numbers.length > 1 ? 'couleurs' : 'couleur'} ${numbers.join(', ')}',
    if (use.parts > 0) plural(use.parts, 'pièce'),
    ...notes,
  ];
  return details.isEmpty
      ? use.kit.name
      : '${use.kit.name} : ${details.join(', ')}';
}

/// The text under a line's code (shopping list and « Commandé »): name,
/// the paint it replaces, then who needs it and why.
String lineDetails(PurchaseLine line) => [
  ?line.paint?.shownName,
  if (line.sheet case final s?) ...[
    sheetDetails(s.sheet),
    if (s.kit case final kit?) 'pour ${kit.name}',
  ],
  if (line.insteadOf != null) 'à la place de ${line.insteadOf!.label}',
  if (line.kind != null)
    supplyDetails(line)
  else
    for (final use in line.uses) useDetails(use),
  if (line.isFree && line.sheet == null) 'ajouté à la main',
  ?line.mark?.note,
].where((s) => s.isNotEmpty).join(' · ');

/// "06/12/2026".
String frenchDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';

/// The list sent to the phone (screen 12), by brand then consumables: a
/// box to tick per article, the kits it is for, and the equivalents to look
/// for when the shop does not have it. Only what is to buy: articles
/// already ordered are never sent (ergonomics lot 5). [kitName] when the
/// list is filtered on one kit.
ExportDocument shoppingDocument({
  required List<PurchaseLine> toBuy,
  required List<Alternative> Function(PurchaseLine) alternatives,
  required DateTime date,
  String? kitName,
}) {
  List<String> notes(PurchaseLine line) {
    final kits = {for (final u in line.uses) u.kit.name};
    final instead = alternatives(line);
    return [
      if (kits.isNotEmpty) 'Pour : ${kits.join(', ')}',
      if (line.sheet?.kit case final kit?) 'Pour : ${kit.name}',
      if (line.isFree && kits.isEmpty) 'Article libre',
      if (line.kind case final kind?)
        'N’importe quel produit de ce type : ${kind.examples}',
      ?line.mark?.note,
      if (instead.isNotEmpty)
        'Si introuvable : ${[for (final a in instead) '${a.entry.label} (${alternativeLabel(a)})'].join(', ')}',
    ];
  }

  ExportItem item(PurchaseLine line) {
    final paint = line.paint;
    return ExportItem(
      strong: paint?.paint.code ?? line.title,
      text: paint == null
          ? (line.sheet == null ? '' : sheetDetails(line.sheet!.sheet))
          : joinShown([paint.brand.name, paint.shownName], ' · '),
      color: paint?.paint.color,
      notes: notes(line),
    );
  }

  return ExportDocument(
    title: kitName == null ? 'Liste d’achats' : 'Liste d’achats · $kitName',
    subtitle:
        'ScaleShade · ${frenchDate(date)} · ${plural(toBuy.length, 'article')}',
    sections: [
      for (final g in byBrand(toBuy))
        ExportSection(
          heading: g.name,
          blocks: [for (final line in g.lines) item(line)],
        ),
    ],
    footer: 'Équivalents indicatifs : vérifiez la teinte en rayon.',
  );
}
