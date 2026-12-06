import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';
import '../steps/step_repository.dart' show ZoneRect;

/// Thrown when declaring a sprue name the kit already has.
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

/// A sprue name that is a letter printed on the sprue ("B", "PE"): its
/// parts are referenced by the letter and a number ("B12").
bool isLetterSprue(String name) => RegExp(r'^[A-Z]{1,2}$').hasMatch(name);

/// Sprue name as stored: spaces tidied, a letter in upper case ("b" → "B");
/// a name ("Carrosserie") is kept as typed.
String normalizeSprueName(String name) {
  final tidy = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  return RegExp(r'^[A-Za-z]{1,2}$').hasMatch(tidy) ? tidy.toUpperCase() : tidy;
}

/// The zone of a sprue on the parts plan; null when not drawn, or when its
/// page was deleted.
ZoneRect? sprueZone(Sprue s) => switch ((s.left, s.top, s.width, s.height)) {
  (final l?, final t?, final w?, final h?) when s.pageId != null => (
    left: l,
    top: t,
    width: w,
    height: h,
  ),
  _ => null,
};

/// How a sprue is called on screen: "Grappe B", or its name.
String sprueTitle(String name) => isLetterSprue(name) ? 'Grappe $name' : name;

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
    return (_db.select(_db.sprues)..where((s) => s.kitId.equals(kitId)))
        .watch()
        .map((list) => list..sort((a, b) => naturalCompare(a.name, b.name)));
  }

  /// Declares a sprue, with its zone on the parts plan when drawn first.
  /// Throws [DuplicateSprueException] when its name is already declared.
  Future<int> addSprue(
    int kitId,
    String name,
    int partCount, {
    int copies = 1,
    int? pageId,
    ZoneRect? zone,
  }) {
    return _db.transaction(() async {
      final normalized = normalizeSprueName(name);
      await _checkName(kitId, normalized);
      return _db
          .into(_db.sprues)
          .insert(
            SpruesCompanion.insert(
              kitId: kitId,
              name: normalized,
              partCount: partCount,
              copies: Value(copies),
              pageId: Value(zone == null ? null : pageId),
              left: Value(zone?.left),
              top: Value(zone?.top),
              width: Value(zone?.width),
              height: Value(zone?.height),
            ),
          );
    });
  }

  /// Draws (or with null, clears) a sprue's zone on a page of the parts
  /// plan, in fractions of the page.
  Future<void> setSprueZone(int sprueId, int? pageId, ZoneRect? zone) {
    return (_db.update(_db.sprues)..where((s) => s.id.equals(sprueId))).write(
      SpruesCompanion(
        pageId: Value(zone == null ? null : pageId),
        left: Value(zone?.left),
        top: Value(zone?.top),
        width: Value(zone?.width),
        height: Value(zone?.height),
      ),
    );
  }

  /// Corrects a sprue. Parts referenced by a letter ("B12") keep their
  /// reference and sprue; parts of a named sprue follow its new name.
  Future<void> updateSprue(
    Sprue sprue,
    String name,
    int partCount, {
    int? copies,
  }) {
    return _db.transaction(() async {
      final normalized = normalizeSprueName(name);
      await _checkName(sprue.kitId, normalized, exceptId: sprue.id);
      await (_db.update(_db.sprues)..where((s) => s.id.equals(sprue.id))).write(
        SpruesCompanion(
          name: Value(normalized),
          partCount: Value(partCount),
          copies: Value.absentIfNull(copies),
        ),
      );
      if (normalized != sprue.name && !isLetterSprue(sprue.name)) {
        await _moveParts(sprue, normalized);
      }
    });
  }

  /// Removes a sprue. Parts of a named sprue lose it (their sprue becomes
  /// unknown); parts referenced by a letter keep it.
  Future<void> deleteSprue(Sprue sprue) {
    return _db.transaction(() async {
      await (_db.delete(_db.sprues)..where((s) => s.id.equals(sprue.id))).go();
      if (!isLetterSprue(sprue.name)) await _moveParts(sprue, null);
    });
  }

  Future<void> _moveParts(Sprue sprue, String? name) {
    return (_db.update(_db.parts)..where(
          (p) => p.kitId.equals(sprue.kitId) & p.sprue.equals(sprue.name),
        ))
        .write(PartsCompanion(sprue: Value(name)));
  }

  Future<void> _checkName(int kitId, String name, {int? exceptId}) async {
    final others =
        await (_db.select(_db.sprues)..where(
              (s) => s.kitId.equals(kitId) & s.id.equals(exceptId ?? -1).not(),
            ))
            .get();
    // "Carrosserie" and "carrosserie" are the same sprue.
    if (others.any((s) => s.name.toLowerCase() == name.toLowerCase())) {
      throw const DuplicateSprueException();
    }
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
  /// The part is created the first time its reference is used; [sprue]
  /// names its sprue when the reference has no letter ("26").
  Future<int> addPlacement({
    required int kitId,
    required int stepId,
    required int pageId,
    required int swatchId,
    required String partReference,
    String? sprue,
    required double x,
    required double y,
  }) {
    return _db.transaction(() async {
      final partId = await _partId(kitId, partReference, sprue);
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
    String? sprue,
    int? swatchId,
  }) {
    return _db.transaction(() async {
      final partId = partReference == null
          ? null
          : await _partId(placed.part.kitId, partReference, sprue);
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

  /// Id of the kit's part with this reference, created when new. Its
  /// sprue is [sprue], else the letters of the reference ("B12" → "B"),
  /// else unknown; a part whose sprue was unknown takes [sprue].
  Future<int> _partId(int kitId, String reference, [String? sprue]) async {
    final normalized = normalizePartReference(reference);
    final letters = sprueOf(normalized);
    final named = sprue ?? (letters.isEmpty ? null : letters);
    final existing =
        await (_db.select(_db.parts)..where(
              (p) => p.kitId.equals(kitId) & p.reference.equals(normalized),
            ))
            .getSingleOrNull();
    if (existing != null) {
      if (sprue != null && sprue != existing.sprue) {
        await (_db.update(_db.parts)..where((p) => p.id.equals(existing.id)))
            .write(PartsCompanion(sprue: Value(sprue)));
      }
      return existing.id;
    }
    return _db
        .into(_db.parts)
        .insert(
          PartsCompanion.insert(
            kitId: kitId,
            reference: normalized,
            sprue: Value(named),
          ),
        );
  }

  /// Removes a part left without a colour, unless the parts plan lists it.
  Future<void> _dropIfUnused(int partId) async {
    final used = await (_db.select(
      _db.placements,
    )..where((p) => p.partId.equals(partId))).get();
    if (used.isEmpty) {
      await (_db.delete(
        _db.parts,
      )..where((p) => p.id.equals(partId) & p.fromPlan.not())).go();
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
