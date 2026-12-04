import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';

/// Thrown when declaring a sprue letter the kit already has.
class DuplicateSprueException implements Exception {
  const DuplicateSprueException();
}

/// A colour placed on a part, with the part.
class PlacedSwatch {
  const PlacedSwatch(this.placement, this.part);

  final Placement placement;
  final Part part;
}

/// Part reference as stored: upper case, no spaces ("b 12" → "B12").
String normalizePartReference(String reference) =>
    reference.replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// Sprue letters at the start of a part reference ("B12" → "B", "PE3" →
/// "PE"); empty when the reference does not start with letters.
String sprueOf(String reference) =>
    RegExp(r'^[A-Z]+').firstMatch(normalizePartReference(reference))?[0] ?? '';

/// Orders part references the way they read: by sprue, then number.
int comparePartReferences(String a, String b) => naturalCompare(a, b);

/// Reads and writes a kit's sprues, parts and placements (a palette colour
/// placed on a part at a step).
class PlacementRepository {
  const PlacementRepository(this._db);

  final AppDatabase _db;

  // -------------------------------------------------------------------------
  // Sprues
  // -------------------------------------------------------------------------

  Stream<List<Sprue>> watchSprues(int kitId) {
    return (_db.select(
      _db.sprues,
    )..where((s) => s.kitId.equals(kitId))).watch().map(
      (list) => list..sort((a, b) => naturalCompare(a.letter, b.letter)),
    );
  }

  /// Declares a sprue. Throws [DuplicateSprueException] when its letter is
  /// already declared.
  Future<void> addSprue(int kitId, String letter, int partCount) {
    return _db.transaction(() async {
      final normalized = letter.trim().toUpperCase();
      await _checkLetter(kitId, normalized);
      await _db
          .into(_db.sprues)
          .insert(
            SpruesCompanion.insert(
              kitId: kitId,
              letter: normalized,
              partCount: partCount,
            ),
          );
    });
  }

  /// Corrects a sprue. Parts already placed keep their reference.
  Future<void> updateSprue(Sprue sprue, String letter, int partCount) {
    return _db.transaction(() async {
      final normalized = letter.trim().toUpperCase();
      await _checkLetter(sprue.kitId, normalized, exceptId: sprue.id);
      await (_db.update(_db.sprues)..where((s) => s.id.equals(sprue.id))).write(
        SpruesCompanion(letter: Value(normalized), partCount: Value(partCount)),
      );
    });
  }

  Future<void> deleteSprue(Sprue sprue) {
    return (_db.delete(_db.sprues)..where((s) => s.id.equals(sprue.id))).go();
  }

  Future<void> _checkLetter(int kitId, String letter, {int? exceptId}) async {
    final clash =
        await (_db.select(_db.sprues)..where(
              (s) =>
                  s.kitId.equals(kitId) &
                  s.letter.equals(letter) &
                  s.id.equals(exceptId ?? -1).not(),
            ))
            .get();
    if (clash.isNotEmpty) throw const DuplicateSprueException();
  }

  /// Marks the manual page showing the sprues, or none.
  Future<void> setSpruePlanPage(int kitId, int? pageId) {
    return (_db.update(_db.kits)..where((k) => k.id.equals(kitId))).write(
      KitsCompanion(spruePlanPageId: Value(pageId)),
    );
  }

  // -------------------------------------------------------------------------
  // Placements
  // -------------------------------------------------------------------------

  /// All placements of the kit, every step, with their part.
  Stream<List<PlacedSwatch>> watchPlacements(int kitId) {
    final query =
        _db.select(_db.placements).join([
            innerJoin(_db.parts, _db.parts.id.equalsExp(_db.placements.partId)),
          ])
          ..where(_db.parts.kitId.equals(kitId))
          ..orderBy([OrderingTerm.asc(_db.placements.id)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PlacedSwatch(row.readTable(_db.placements), row.readTable(_db.parts)),
      ],
    );
  }

  /// Places a colour on a part, at a point of a page (fractions 0 to 1).
  /// The part is created the first time its reference is used.
  Future<int> addPlacement({
    required int kitId,
    required int stepId,
    required int pageId,
    required int swatchId,
    required String partReference,
    required double x,
    required double y,
  }) {
    return _db.transaction(() async {
      final partId = await _partId(kitId, partReference);
      return _db
          .into(_db.placements)
          .insert(
            PlacementsCompanion.insert(
              stepId: stepId,
              partId: partId,
              swatchId: swatchId,
              pageId: pageId,
              x: x,
              y: y,
            ),
          );
    });
  }

  /// Changes the part or the colour of a placement.
  Future<void> updatePlacement(
    PlacedSwatch placed, {
    String? partReference,
    int? swatchId,
  }) {
    return _db.transaction(() async {
      final partId = partReference == null
          ? null
          : await _partId(placed.part.kitId, partReference);
      await (_db.update(
        _db.placements,
      )..where((p) => p.id.equals(placed.placement.id))).write(
        PlacementsCompanion(
          partId: Value.absentIfNull(partId),
          swatchId: Value.absentIfNull(swatchId),
        ),
      );
      if (partId != null && partId != placed.part.id) {
        await _dropIfUnused(placed.part.id);
      }
    });
  }

  /// Ticks (or unticks) colours as painted.
  Future<void> setPainted(Iterable<int> placementIds, bool painted) {
    return (_db.update(_db.placements)
          ..where((p) => p.id.isIn(placementIds.toList())))
        .write(PlacementsCompanion(isPainted: Value(painted)));
  }

  /// Moves a placement on its page.
  Future<void> movePlacement(int placementId, double x, double y) {
    return (_db.update(_db.placements)..where((p) => p.id.equals(placementId)))
        .write(PlacementsCompanion(x: Value(x), y: Value(y)));
  }

  /// Removes a placement; its part goes too when nothing else uses it.
  Future<void> deletePlacement(PlacedSwatch placed) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.placements,
      )..where((p) => p.id.equals(placed.placement.id))).go();
      await _dropIfUnused(placed.part.id);
    });
  }

  /// Id of the kit's part with this reference, created when new.
  Future<int> _partId(int kitId, String reference) async {
    final normalized = normalizePartReference(reference);
    final existing =
        await (_db.select(_db.parts)..where(
              (p) => p.kitId.equals(kitId) & p.reference.equals(normalized),
            ))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    return _db
        .into(_db.parts)
        .insert(
          PartsCompanion.insert(
            kitId: kitId,
            reference: normalized,
            sprue: sprueOf(normalized),
          ),
        );
  }

  Future<void> _dropIfUnused(int partId) async {
    final used = await (_db.select(
      _db.placements,
    )..where((p) => p.partId.equals(partId))).get();
    if (used.isEmpty) {
      await (_db.delete(_db.parts)..where((p) => p.id.equals(partId))).go();
    }
  }
}

final placementRepositoryProvider = Provider<PlacementRepository>(
  (ref) => PlacementRepository(ref.watch(databaseProvider)),
);

final spruesProvider = StreamProvider.family<List<Sprue>, int>(
  (ref, kitId) => ref.watch(placementRepositoryProvider).watchSprues(kitId),
);

final placementsProvider = StreamProvider.family<List<PlacedSwatch>, int>(
  (ref, kitId) => ref.watch(placementRepositoryProvider).watchPlacements(kitId),
);
