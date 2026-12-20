import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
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

/// A decal placement with its decal's number and its sheet.
class PlacedDecal {
  const PlacedDecal({
    required this.placement,
    required this.number,
    required this.sheet,
  });

  final DecalPlacement placement;
  final String number;
  final DecalSheet sheet;

  int get id => placement.id;
  int? get linkedTo => placement.linkedPlacementId;
  bool get linked => placement.linkedPlacementId != null;

  ZoneRect get box => (
    left: placement.left,
    top: placement.top,
    width: placement.width,
    height: placement.height,
  );
}

/// What a removal took away, to put it back (« Annuler »).
typedef RemovedDecals =
    List<({DecalPlacement placement, int sheetId, String number})>;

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

  /// Every decal placement of a kit, every step and page.
  Stream<List<PlacedDecal>> watchPlacedDecals(int kitId) {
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
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PlacedDecal(
            placement: row.readTable(_db.decalPlacements),
            number: row.readTable(_db.decals).number,
            sheet: row.readTable(_db.decalSheets),
          ),
      ],
    );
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
  /// placement. Returns the placement's id.
  Future<int> placeDecal({
    required int kitId,
    required int stepId,
    required int pageId,
    required int sheetId,
    required String number,
    required ZoneRect box,
    String? scheme,
    int? linkedPlacementId,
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
      final removed =
          <({DecalPlacement placement, int sheetId, String number})>[];
      final decalIds = <int>{};
      for (final p in [placement, ...linked]) {
        final decal = await (_db.select(
          _db.decals,
        )..where((d) => d.id.equals(p.decalId))).getSingle();
        removed.add((
          placement: p,
          sheetId: decal.sheetId,
          number: decal.number,
        ));
        decalIds.add(decal.id);
      }
      await (_db.delete(_db.decalPlacements)..where(
            (p) =>
                p.id.equals(placementId) |
                p.linkedPlacementId.equals(placementId),
          ))
          .go();
      final used = _db.selectOnly(_db.decalPlacements)
        ..addColumns([_db.decalPlacements.decalId]);
      await (_db.delete(
        _db.decals,
      )..where((d) => d.id.isIn(decalIds) & d.id.isNotInQuery(used))).go();
      return removed;
    });
  }

  /// Puts back what [deletePlacement] removed, with the same ids, so that
  /// links stay right.
  Future<void> restore(RemovedDecals removed) {
    return _db.transaction(() async {
      for (final (:placement, :sheetId, :number) in removed) {
        final decalId = await _decalOf(sheetId, number);
        await _db
            .into(_db.decalPlacements)
            .insert(
              placement.toCompanion(true).copyWith(decalId: Value(decalId)),
              mode: InsertMode.insertOrIgnore,
            );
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
