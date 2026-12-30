import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import '../palette/palette_repository.dart';
import '../steps/step_repository.dart' show ZoneRect;
import 'label_box.dart';

/// Decals laid on the manual (brick 10b, docs/specs_decalques.md §3.2,
/// §3.3): with the "Décal" tool, a sheet, a number and a touch on the
/// printed marker. A decal is born at its first placement; each placement
/// counts for one decal. On a marking page, a marker of a decal already
/// laid at a step is linked to it ([DecalPlacement.linkedPlacementId]),
/// never counted twice.

/// Width of the box of a printed decal marker when none is found around the
/// touch, in fractions of the page width (as a step reference).
const decalBoxWidth = 0.04;

/// A decal placement with its decal's number and its sheet; for a damaged
/// decal, the decal laid instead or the colours painted instead (10c).
class PlacedDecal {
  const PlacedDecal({
    required this.placement,
    required this.number,
    required this.sheet,
    this.replacedBy,
    this.swatchIds = const [],
  });

  final DecalPlacement placement;
  final String number;
  final DecalSheet sheet;

  /// The decal laid instead of a damaged one.
  final ({String number, DecalSheet sheet})? replacedBy;

  /// Palette colours painted instead of a damaged decal.
  final List<int> swatchIds;

  int get id => placement.id;
  int? get linkedTo => placement.linkedPlacementId;
  bool get linked => placement.linkedPlacementId != null;
  DecalState get state => placement.state;
  DecalDamageOutcome? get outcome => placement.damageOutcome;

  /// Nothing left to do at the workbench: laid, or damaged and dealt with
  /// (replaced, painted instead, ignored).
  bool get done =>
      state == DecalState.applied ||
      (state == DecalState.damaged && outcome != null);

  ZoneRect get box => (
    left: placement.left,
    top: placement.top,
    width: placement.width,
    height: placement.height,
  );
}

/// What a removal took away, to put it back (« Annuler »).
typedef RemovedDecal = ({
  DecalPlacement placement,
  int sheetId,
  String number,
  ({int sheetId, String number})? replacement,
  List<int> swatchIds,
});
typedef RemovedDecals = List<RemovedDecal>;

/// A typed number as stored: free text (`14a`, `A12`, `KB-3`), without
/// spaces, letters kept as typed.
String normalizeDecalNumber(String number) =>
    number.replaceAll(RegExp(r'\s'), '');

/// Whether two numbers name the same decal: case does not count (`14A` is
/// `14a`).
bool sameDecalNumber(String a, String b) =>
    normalizeDecalNumber(a).toLowerCase() ==
    normalizeDecalNumber(b).toLowerCase();

/// Orders decal numbers as printed, numbers counted as numbers: `3`, `14`,
/// `14a`, `14b`, `21`, then those starting with a letter (`A2`, `A12`,
/// `B1`).
int compareDecalNumbers(String a, String b) {
  final chunk = RegExp(r'\d+|\D+');
  final ca = [for (final m in chunk.allMatches(a.toLowerCase())) m[0]!];
  final cb = [for (final m in chunk.allMatches(b.toLowerCase())) m[0]!];
  for (var i = 0; i < ca.length && i < cb.length; i++) {
    final na = int.tryParse(ca[i]);
    final nb = int.tryParse(cb[i]);
    final order = switch ((na, nb)) {
      (final x?, final y?) => x.compareTo(y),
      (_?, null) => -1,
      (null, _?) => 1,
      _ => ca[i].compareTo(cb[i]),
    };
    if (order != 0) return order;
  }
  return ca.length.compareTo(cb.length);
}

/// Short name of a sheet in the tool's tabs and lists: « Boîte » (« Boîte 2 »
/// for a second box sheet), or the maker and reference of an aftermarket
/// sheet (« Cartograf 48-112 »).
String sheetLabel(DecalSheet sheet, List<DecalSheet> sheets) {
  if (sheet.origin == DecalSheetOrigin.kit) {
    final box = [
      for (final s in sheets)
        if (s.origin == DecalSheetOrigin.kit) s.id,
    ];
    final rank = box.indexOf(sheet.id) + 1;
    return rank <= 1 ? 'Boîte' : 'Boîte $rank';
  }
  final name = '${sheet.brand} ${sheet.reference}'.trim();
  return name.isEmpty ? 'Planche ${sheet.id}' : name;
}

/// Placements of a step a marker of a marking step of [markingScheme] can
/// be linked to, for the decal [number] of sheet [sheetId]: laid at an
/// assembly step ([assemblyStepIds]), of a compatible scheme, and not
/// linked yet. The first one comes first.
List<PlacedDecal> linkCandidates({
  required List<PlacedDecal> decals,
  required Set<int> assemblyStepIds,
  required int sheetId,
  required String number,
  required String? markingScheme,
}) {
  final taken = {for (final d in decals) ?d.linkedTo};
  return [
    for (final d in decals)
      if (assemblyStepIds.contains(d.placement.stepId) &&
          d.sheet.id == sheetId &&
          sameDecalNumber(d.number, number) &&
          !taken.contains(d.id) &&
          (markingScheme == null ||
              d.placement.scheme == null ||
              d.placement.scheme == markingScheme))
        d,
  ]..sort((a, b) => a.id.compareTo(b.id));
}

class DecalRepository {
  const DecalRepository(this._db);

  final AppDatabase _db;

  /// Sheets of a kit: the box sheets first, then the aftermarket ones.
  Stream<List<DecalSheet>> watchSheets(int kitId) {
    final query = _db.select(_db.decalSheets)
      ..where((s) => s.kitId.equals(kitId));
    return query.watch().map(
      (sheets) => [...sheets]
        ..sort((a, b) {
          final ka = a.origin == DecalSheetOrigin.kit ? 0 : 1;
          final kb = b.origin == DecalSheetOrigin.kit ? 0 : 1;
          return ka != kb ? ka.compareTo(kb) : a.id.compareTo(b.id);
        }),
    );
  }

  /// Every decal placement of a kit, every step and page, with what became
  /// of the damaged ones.
  /// Drift watches the tables read and reads again on each change, the
  /// first time included: no change is missed between the first read and
  /// the subscription.
  Stream<List<PlacedDecal>> watchPlacedDecals(int kitId) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.decalPlacements,
          _db.decals,
          _db.decalSheets,
          _db.decalPlacementColours,
        },
      )
      .watch()
      .asyncMap((_) => _placedDecals(kitId));

  Future<List<PlacedDecal>> _placedDecals(int kitId) async {
    final query =
        _db.select(_db.decalPlacements).join([
            innerJoin(
              _db.decals,
              _db.decals.id.equalsExp(_db.decalPlacements.decalId),
            ),
            innerJoin(
              _db.decalSheets,
              _db.decalSheets.id.equalsExp(_db.decals.sheetId),
            ),
          ])
          ..where(_db.decalPlacements.kitId.equals(kitId))
          ..orderBy([OrderingTerm.asc(_db.decalPlacements.id)]);
    final rows = await query.get();
    final placements = [for (final r in rows) r.readTable(_db.decalPlacements)];
    final ids = [for (final p in placements) p.id];
    final colours = await (_db.select(
      _db.decalPlacementColours,
    )..where((c) => c.placementId.isIn(ids))).get();
    final replacedIds = {for (final p in placements) ?p.replacedById};
    final replacements = {
      for (final r in await (_db.select(_db.decals).join([
        innerJoin(
          _db.decalSheets,
          _db.decalSheets.id.equalsExp(_db.decals.sheetId),
        ),
      ])..where(_db.decals.id.isIn(replacedIds))).get())
        r.readTable(_db.decals).id: (
          number: r.readTable(_db.decals).number,
          sheet: r.readTable(_db.decalSheets),
        ),
    };
    return [
      for (final row in rows)
        if (row.readTable(_db.decalPlacements) case final p)
          PlacedDecal(
            placement: p,
            number: row.readTable(_db.decals).number,
            sheet: row.readTable(_db.decalSheets),
            replacedBy: replacements[p.replacedById],
            swatchIds: [
              for (final c in colours)
                if (c.placementId == p.id) c.swatchId,
            ],
          ),
    ];
  }

  /// A decal laid (or back to « à poser »): what became of it when damaged
  /// is forgotten, colours painted instead included.
  Future<void> setApplied(int placementId, bool applied) {
    return _db.transaction(() async {
      final colours = await _clearDamage(placementId);
      await (_db.update(
        _db.decalPlacements,
      )..where((p) => p.id.equals(placementId))).write(
        DecalPlacementsCompanion(
          state: Value(applied ? DecalState.applied : DecalState.todo),
        ),
      );
      await _deleteUnusedDecalSwatches(colours);
    });
  }

  /// A damaged decal (brick 10c, spec §3.5), and what becomes of it:
  /// [DecalDamageOutcome.replaced] by the decal [replacementNumber] of sheet
  /// [replacementSheetId], [DecalDamageOutcome.painted] in [swatchIds]
  /// (paint needs of the kit), [DecalDamageOutcome.ignored], or null while
  /// undecided. A former outcome is dropped, its colours included.
  Future<void> setDamaged(
    int placementId, {
    DecalDamageOutcome? outcome,
    int? replacementSheetId,
    String? replacementNumber,
    List<int> swatchIds = const [],
  }) {
    return _db.transaction(() async {
      final colours = await _clearDamage(placementId);
      int? replacedById;
      if (outcome == DecalDamageOutcome.replaced) {
        final number = normalizeDecalNumber(replacementNumber ?? '');
        if (replacementSheetId == null || number.isEmpty) {
          throw ArgumentError('A replacement needs a sheet and a number');
        }
        replacedById = await _decalOf(replacementSheetId, number);
      }
      await (_db.update(
        _db.decalPlacements,
      )..where((p) => p.id.equals(placementId))).write(
        DecalPlacementsCompanion(
          state: const Value(DecalState.damaged),
          damageOutcome: Value(outcome),
          replacedById: Value(replacedById),
        ),
      );
      if (outcome == DecalDamageOutcome.painted) {
        for (final id in swatchIds.toSet()) {
          await _db
              .into(_db.decalPlacementColours)
              .insert(
                DecalPlacementColoursCompanion.insert(
                  placementId: placementId,
                  swatchId: id,
                ),
              );
        }
      }
      // After the new colours: a colour kept is still used.
      await _deleteUnusedDecalSwatches(colours);
    });
  }

  /// Forgets what became of a damaged decal: its colours, its replacement
  /// (a replacement decal laid nowhere goes). Returns the colours it had:
  /// the caller deletes those added for it and used nowhere any more.
  Future<Set<int>> _clearDamage(int placementId) async {
    final placement = await _placement(placementId);
    if (placement == null) return const {};
    final colours = await (_db.select(
      _db.decalPlacementColours,
    )..where((c) => c.placementId.equals(placementId))).get();
    await (_db.delete(
      _db.decalPlacementColours,
    )..where((c) => c.placementId.equals(placementId))).go();
    await (_db.update(
      _db.decalPlacements,
    )..where((p) => p.id.equals(placementId))).write(
      const DecalPlacementsCompanion(
        damageOutcome: Value(null),
        replacedById: Value(null),
      ),
    );
    if (placement.replacedById case final old?) {
      await _deleteUnusedDecals({old});
    }
    return {for (final c in colours) c.swatchId};
  }

  /// Deletes those of [swatchIds] added for a decal (« + Nouvelle couleur »)
  /// and used nowhere any more: no part, mark or decal paints them.
  Future<void> _deleteUnusedDecalSwatches(Set<int> swatchIds) async {
    if (swatchIds.isEmpty) return;
    final candidates = await (_db.select(
      _db.paletteSwatches,
    )..where((s) => s.id.isIn(swatchIds) & s.addedForDecal.equals(true))).get();
    for (final swatch in candidates) {
      final id = swatch.id;
      final used =
          await (_db.select(_db.placementColours)
                ..where((c) => c.swatchId.equals(id))
                ..limit(1))
              .get();
      final marked =
          await (_db.select(_db.colourMarks)
                ..where((m) => m.swatchId.equals(id))
                ..limit(1))
              .get();
      final painted =
          await (_db.select(_db.decalPlacementColours)
                ..where((c) => c.swatchId.equals(id))
                ..limit(1))
              .get();
      // A variant may use it too (brick 9).
      final matched =
          await (_db.select(_db.variantSwatchTargets)
                ..where((t) => t.targetSwatchId.equals(id))
                ..limit(1))
              .get();
      final retouched =
          await (_db.select(_db.variantPlacementColours)
                ..where((c) => c.swatchId.equals(id))
                ..limit(1))
              .get();
      if (used.isEmpty &&
          marked.isEmpty &&
          painted.isEmpty &&
          matched.isEmpty &&
          retouched.isEmpty) {
        await PaletteRepository(_db).deleteSwatch(swatch);
      }
    }
  }

  /// Deletes those of [decalIds] neither laid nor laid instead of another.
  Future<void> _deleteUnusedDecals(Set<int> decalIds) async {
    final laid = _db.selectOnly(_db.decalPlacements)
      ..addColumns([_db.decalPlacements.decalId]);
    final instead = _db.selectOnly(_db.decalPlacements)
      ..addColumns([_db.decalPlacements.replacedById])
      ..where(_db.decalPlacements.replacedById.isNotNull());
    await (_db.delete(_db.decals)..where(
          (d) =>
              d.id.isIn(decalIds) &
              d.id.isNotInQuery(laid) &
              d.id.isNotInQuery(instead),
        ))
        .go();
  }

  /// The kit's box sheet, made when it has none (a kit always gets one,
  /// brick 10a).
  Future<int> boxSheetOf(int kitId) async {
    final sheet =
        await (_db.select(_db.decalSheets)
              ..where(
                (s) =>
                    s.kitId.equals(kitId) &
                    s.origin.equalsValue(DecalSheetOrigin.kit),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.id)])
              ..limit(1))
            .getSingleOrNull();
    if (sheet != null) return sheet.id;
    return _db
        .into(_db.decalSheets)
        .insert(
          DecalSheetsCompanion.insert(
            origin: DecalSheetOrigin.kit,
            kitId: Value(kitId),
          ),
        );
  }

  /// Lays the decal [number] of sheet [sheetId] at a step, its printed
  /// marker boxed in [box]; the decal is made at its first placement. With
  /// [linkedPlacementId], the marker of a marking page is linked to that
  /// placement; with [variantId], it is laid for that variant only (brick
  /// 9). Returns the placement's id.
  Future<int> placeDecal({
    required int kitId,
    required int stepId,
    required int pageId,
    required int sheetId,
    required String number,
    required ZoneRect box,
    String? scheme,
    int? linkedPlacementId,
    int? variantId,
  }) {
    return _db.transaction(() async {
      final decalId = await _decalOf(sheetId, normalizeDecalNumber(number));
      return _db
          .into(_db.decalPlacements)
          .insert(
            DecalPlacementsCompanion.insert(
              kitId: kitId,
              stepId: stepId,
              pageId: pageId,
              decalId: decalId,
              scheme: Value(scheme),
              left: box.left,
              top: box.top,
              width: box.width,
              height: box.height,
              linkedPlacementId: Value(linkedPlacementId),
              variantId: Value(variantId),
            ),
          );
    });
  }

  Future<int> _decalOf(int sheetId, String number) async {
    final decal =
        await (_db.select(_db.decals)
              ..where(
                (d) =>
                    d.sheetId.equals(sheetId) &
                    d.number.lower().equals(number.toLowerCase()),
              )
              ..limit(1))
            .getSingleOrNull();
    if (decal != null) return decal.id;
    return _db
        .into(_db.decals)
        .insert(DecalsCompanion.insert(sheetId: sheetId, number: number));
  }

  /// Finds the box of the printed number around point [x], [y] in the page
  /// image (background isolate) and gives it to the placement, unless it
  /// moved meanwhile. Returns whether one was found; the box made at the
  /// touch stays otherwise.
  Future<bool> boxMarker(
    int placementId,
    double x,
    double y,
    PhotoStore store,
  ) async {
    final placement = await _placement(placementId);
    if (placement == null) return false;
    final page = await (_db.select(
      _db.manualPages,
    )..where((p) => p.id.equals(placement.pageId))).getSingleOrNull();
    if (page == null) return false;
    final file = store.fileOf(page.imagePath);
    if (!await file.exists()) return false;
    final bytes = await file.readAsBytes();
    final box = await Isolate.run(() => findLabelBoxInImage(bytes, x, y));
    if (box == null) return false;
    await (_db.update(_db.decalPlacements)..where(
          (p) =>
              p.id.equals(placementId) &
              p.left.equals(placement.left) &
              p.top.equals(placement.top),
        ))
        .write(
          DecalPlacementsCompanion(
            left: Value(box.left),
            top: Value(box.top),
            width: Value(box.width),
            height: Value(box.height),
          ),
        );
    return true;
  }

  Future<DecalPlacement?> _placement(int id) => (_db.select(
    _db.decalPlacements,
  )..where((p) => p.id.equals(id))).getSingleOrNull();

  /// Moves or resizes the box of a placement's printed marker.
  Future<void> updateBox(int placementId, ZoneRect box) {
    return (_db.update(
      _db.decalPlacements,
    )..where((p) => p.id.equals(placementId))).write(
      DecalPlacementsCompanion(
        left: Value(box.left),
        top: Value(box.top),
        width: Value(box.width),
        height: Value(box.height),
      ),
    );
  }

  /// Scheme of a placement (null: all schemes).
  Future<void> setScheme(int placementId, String? scheme) {
    return (_db.update(_db.decalPlacements)
          ..where((p) => p.id.equals(placementId)))
        .write(DecalPlacementsCompanion(scheme: Value(scheme)));
  }

  /// A marker of a marking page counted apart: no longer linked to the
  /// placement of its step (a second copy of the decal).
  Future<void> unlink(int placementId) {
    return (_db.update(_db.decalPlacements)
          ..where((p) => p.id.equals(placementId)))
        .write(const DecalPlacementsCompanion(linkedPlacementId: Value(null)));
  }

  /// Removes a placement, with the markers of marking pages linked to it.
  /// A decal left without placement goes too. Returns what went, for
  /// [restore].
  Future<RemovedDecals> deletePlacement(int placementId) {
    return _db.transaction(() async {
      final placement = await _placement(placementId);
      if (placement == null) return const [];
      final linked = await (_db.select(
        _db.decalPlacements,
      )..where((p) => p.linkedPlacementId.equals(placementId))).get();
      final removed = <RemovedDecal>[];
      final decalIds = <int>{};
      Future<Decal?> decalOf(int? id) => id == null
          ? Future.value()
          : (_db.select(
              _db.decals,
            )..where((d) => d.id.equals(id))).getSingleOrNull();
      for (final p in [placement, ...linked]) {
        final decal = (await decalOf(p.decalId))!;
        final replacement = await decalOf(p.replacedById);
        final colours = await (_db.select(
          _db.decalPlacementColours,
        )..where((c) => c.placementId.equals(p.id))).get();
        removed.add((
          placement: p,
          sheetId: decal.sheetId,
          number: decal.number,
          replacement: replacement == null
              ? null
              : (sheetId: replacement.sheetId, number: replacement.number),
          swatchIds: [for (final c in colours) c.swatchId],
        ));
        decalIds.addAll([decal.id, ?replacement?.id]);
      }
      await (_db.delete(_db.decalPlacements)..where(
            (p) =>
                p.id.equals(placementId) |
                p.linkedPlacementId.equals(placementId),
          ))
          .go();
      await _deleteUnusedDecals(decalIds);
      return removed;
    });
  }

  /// Puts back what [deletePlacement] removed, with the same ids, so that
  /// links stay right.
  Future<void> restore(RemovedDecals removed) {
    return _db.transaction(() async {
      for (final (:placement, :sheetId, :number, :replacement, :swatchIds)
          in removed) {
        final decalId = await _decalOf(sheetId, number);
        final replacedById = replacement == null
            ? null
            : await _decalOf(replacement.sheetId, replacement.number);
        // Already back (a second « Annuler »): its colours are too.
        if (await _placement(placement.id) != null) continue;
        await _db
            .into(_db.decalPlacements)
            .insert(
              placement
                  .toCompanion(true)
                  .copyWith(
                    decalId: Value(decalId),
                    replacedById: Value(replacedById),
                  ),
            );
        for (final id in swatchIds) {
          await _db
              .into(_db.decalPlacementColours)
              .insert(
                DecalPlacementColoursCompanion.insert(
                  placementId: placement.id,
                  swatchId: id,
                ),
              );
        }
      }
    });
  }
}

final decalRepositoryProvider = Provider<DecalRepository>(
  (ref) => DecalRepository(ref.watch(databaseProvider)),
);

/// Decal sheets of one kit, box sheets first.
final decalSheetsProvider = StreamProvider.family<List<DecalSheet>, int>(
  (ref, kitId) => ref.watch(decalRepositoryProvider).watchSheets(kitId),
);

/// Every decal placement of one kit.
final placedDecalsProvider = StreamProvider.family<List<PlacedDecal>, int>(
  (ref, kitId) => ref.watch(decalRepositoryProvider).watchPlacedDecals(kitId),
);
