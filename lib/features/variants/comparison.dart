/// « Comparaison » of the schemes of a kit (brick 9c, docs/specs_variantes.md
/// §4): what each colour of the original becomes in each variant. Computed,
/// read only.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart' show DecalSheet;
import '../../core/database/enums.dart' show DecalSheetOrigin;
import '../../core/export/export_document.dart';
import '../../core/utils/paint_name.dart';
import '../../core/utils/plural.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/decal_repository.dart';
import '../shopping/shopping_list.dart' show frenchDate;
import 'sharing.dart';
import 'variant_data.dart';
import 'variant_repository.dart';

/// A scheme to compare.
typedef ComparedScheme = ({ResolvedScheme scheme, Sharing? sharing});

/// What one variant makes of a colour.
class ComparedCell {
  const ComparedCell(this.colours, {this.unchanged = false, this.toShare = 0});

  final List<SwatchReview> colours;
  final bool unchanged;

  /// Parts and marks still « à répartir ».
  final int toShare;
}

class ComparedRow {
  const ComparedRow({
    required this.label,
    required this.cells,
    this.original,
    this.inOriginal = true,
  });

  /// « 5 », or « V1 » for the colours added by touch-ups.
  final String label;

  /// The colour of the original; null for one added by a variant.
  final SwatchReview? original;

  /// Whether the original scheme shown (A/B/C) uses it.
  final bool inOriginal;

  /// One per variant; null (« — ») when it does not have the colour.
  final List<ComparedCell?> cells;
}

class Comparison {
  const Comparison({
    required this.original,
    required this.variants,
    required this.rows,
    required this.originalSheets,
    required this.variantSheets,
  });

  final ResolvedScheme original;
  final List<ResolvedScheme> variants;
  final List<ComparedRow> rows;

  /// « Planche(s) »: « Boîte · Cartograf 48-112 », « — » without any; null
  /// and empty when the kit has no decal at all.
  final String? originalSheets;
  final List<String> variantSheets;
}

/// Compares [original] with its [variants]. A colour of the manual that no
/// scheme here uses is left out.
Comparison compareSchemes({
  required ResolvedScheme original,
  required List<ComparedScheme> variants,
  List<DecalSheet> sheets = const [],
  List<PlacedDecal> decals = const [],
}) {
  bool uses(ResolvedScheme scheme, SwatchReview r) =>
      r.swatch.scheme == null || r.swatch.scheme == scheme.scheme;

  ComparedCell? cellOf(ComparedScheme s, SwatchReview r) {
    if (!uses(s.scheme, r)) return null;
    final id = r.swatch.id;
    final targets = s.scheme.colours.targetsOf(id);
    return ComparedCell(
      [for (final t in targets) ?s.scheme.all[t]],
      unchanged: targets.length == 1 && targets.single == id,
      toShare: s.sharing?.countOf(id) ?? 0,
    );
  }

  final palette = [
    for (final r in original.all.values)
      if (uses(original, r) || variants.any((v) => uses(v.scheme, r))) r,
  ]..sort((a, b) => compareSwatches(a.swatch, b.swatch));

  // Colours of a variant that no colour of the original becomes: those of
  // its touch-ups. « V1 » of one and of another share a row.
  Map<String, SwatchReview> addedBy(ResolvedScheme scheme) {
    final shown = {
      for (final r in palette)
        if (uses(scheme, r)) ...scheme.colours.targetsOf(r.swatch.id),
    };
    return {
      for (final r in scheme.reviews)
        if (r.swatch is VariantSwatch && !shown.contains(r.swatch.id))
          r.swatch.label: r,
    };
  }

  final added = [for (final v in variants) addedBy(v.scheme)];
  final byLabel = {for (final a in added) ...a};
  final labels = byLabel.keys.toList()
    ..sort((a, b) => compareSwatches(byLabel[a]!.swatch, byLabel[b]!.swatch));

  // An aftermarket sheet counts as soon as it is kept for the scheme; the
  // box's once one of its decals is laid.
  String sheetsOf(ResolvedScheme scheme) {
    final laid = {
      for (final d in scheme.colours.decalsOf(decals))
        if (d.placement.scheme == null || d.placement.scheme == scheme.scheme)
          d.sheet.id,
    };
    final names = [
      for (final s in sheets)
        if (laid.contains(s.id) ||
            (s.origin != DecalSheetOrigin.kit &&
                (s.variantId == null || s.variantId == scheme.variant?.id)))
          sheetLabel(s, sheets),
    ];
    return names.isEmpty ? '—' : names.join(' · ');
  }

  final originalSheets = sheetsOf(original);
  final variantSheets = [for (final v in variants) sheetsOf(v.scheme)];
  final anySheet = [originalSheets, ...variantSheets].any((s) => s != '—');
  return Comparison(
    original: original,
    variants: [for (final v in variants) v.scheme],
    rows: [
      for (final r in palette)
        ComparedRow(
          label: r.swatch.label,
          original: r,
          inOriginal: uses(original, r),
          cells: [for (final v in variants) cellOf(v, r)],
        ),
      for (final label in labels)
        ComparedRow(
          label: label,
          inOriginal: false,
          cells: [
            for (final a in added)
              if (a[label] case final r?) ComparedCell([r]) else null,
          ],
        ),
    ],
    originalSheets: anySheet ? originalSheets : null,
    variantSheets: anySheet ? variantSheets : const [],
  );
}

/// The comparison of a kit; null while loading.
final comparisonProvider = Provider.family<Comparison?, int>((ref, kitId) {
  final original = ref.watch(schemeProvider((kitId: kitId, variantId: null)));
  final variants = ref.watch(variantsProvider(kitId)).value;
  final sheets = ref.watch(decalSheetsProvider(kitId)).value;
  final decals = ref.watch(placedDecalsProvider(kitId)).value;
  if (original == null ||
      variants == null ||
      sheets == null ||
      decals == null) {
    return null;
  }
  final compared = <ComparedScheme>[];
  for (final v in variants) {
    final key = (kitId: kitId, variantId: v.id);
    final scheme = ref.watch(schemeProvider(key));
    if (scheme == null) return null;
    compared.add((scheme: scheme, sharing: ref.watch(sharingProvider(key))));
  }
  return compareSchemes(
    original: original,
    variants: compared,
    sheets: sheets,
    decals: decals,
  );
});

/// The comparison as one table, to export.
ExportDocument comparisonDocument(
  Comparison comparison, {
  required DateTime date,
}) {
  final original = comparison.original;
  String colour(SwatchReview r) => joinShown([
    r.swatch.manualCode,
    ?r.manualPaint?.shownName,
    if (r.status == SwatchStatus.missing) '(manquante)',
  ]);
  String cell(ComparedCell? c) => switch (c) {
    null => '—',
    ComparedCell(unchanged: true) => 'inchangée',
    ComparedCell(:final colours, :final toShare) => [
      for (final r in colours) '${r.swatch.label} : ${colour(r)}',
      if (toShare > 0) '$toShare à répartir',
    ].join(' ; '),
  };
  return ExportDocument(
    title: 'Schémas · ${original.kit.name}',
    subtitle:
        'ScaleShade · ${frenchDate(date)} · '
        '${plural(comparison.variants.length, 'variante')}',
    sections: [
      ExportSection(
        heading: 'Comparaison',
        blocks: [
          ExportTable(
            headers: [
              'N°',
              schemeTitle(original),
              for (final v in comparison.variants) schemeTitle(v),
            ],
            rows: [
              for (final row in comparison.rows)
                [
                  row.label,
                  switch (row.original) {
                    null => '—',
                    final r when row.inOriginal => colour(r),
                    final r => '${colour(r)} (schéma ${r.swatch.scheme})',
                  },
                  for (final c in row.cells) cell(c),
                ],
              if (comparison.originalSheets case final sheets?)
                ['Planche(s)', sheets, ...comparison.variantSheets],
            ],
          ),
        ],
      ),
    ],
  );
}

/// Column title: « Original · schéma A », « Désert · schéma B ».
String schemeTitle(ResolvedScheme scheme) => [
  scheme.variant?.name ?? 'Original',
  if (scheme.scheme != null) 'schéma ${scheme.scheme}',
].join(' · ');
