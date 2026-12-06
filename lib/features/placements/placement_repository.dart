import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../parts/parts_repository.dart';

export '../parts/parts_repository.dart'
    show
        comparePartReferences,
        isLetterSprue,
        normalizePartReference,
        partsProvider,
        sprueOf,
        sprueTitle,
        spruesProvider;

/// A colour placed on a part, with the part; [part] is null for a colour
/// tied to the drawing with no part named.
class PlacedSwatch {
  const PlacedSwatch(this.placement, this.part);

  final Placement placement;
  final Part? part;

  /// The part's name, or « sans pièce ».
  String get partLabel => part?.reference ?? 'sans pièce';
}

/// Reads and writes a kit's placements (a palette colour placed on a part
/// at a step). Sprues and parts: PartsRepository.
class PlacementRepository {
  const PlacementRepository(this._db);

  final AppDatabase _db;

  PartsRepository get _parts => PartsRepository(_db);

  /// The placements of the kit, every step, with their part.
  Stream<List<PlacedSwatch>> watchPlacements(int kitId) {
    final query =
        _db.select(_db.placements).join([
            innerJoin(
              _db.buildSteps,
              _db.buildSteps.id.equalsExp(_db.placements.stepId),
            ),
            leftOuterJoin(
              _db.parts,
              _db.parts.id.equalsExp(_db.placements.partId),
            ),
          ])
          ..where(_db.buildSteps.kitId.equals(kitId))
          ..orderBy([OrderingTerm.asc(_db.placements.id)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          PlacedSwatch(
            row.readTable(_db.placements),
            row.readTableOrNull(_db.parts),
          ),
      ],
    );
  }

  /// Places a colour on a part, at a point of a page (fractions 0 to 1).
  /// A part not declared yet is added ([sprue] names its sprue when the
  /// reference has no letter, "26"). No [partReference]: a colour with no
  /// part.
  Future<int> addPlacement({
    required int kitId,
    required int stepId,
    required int pageId,
    required int swatchId,
    required String? partReference,
    String? sprue,
    required double x,
    required double y,
    bool painted = false,
  }) {
    return _db.transaction(() async {
      final partId = partReference == null
          ? null
          : await _parts.ensurePart(kitId, partReference, sprueName: sprue);
      return _db
          .into(_db.placements)
          .insert(
            PlacementsCompanion.insert(
              stepId: stepId,
              partId: Value(partId),
              swatchId: swatchId,
              pageId: pageId,
              x: x,
              y: y,
              isPainted: Value(painted),
            ),
          );
    });
  }

  /// Changes the part or the colour of a placement.
  Future<void> updatePlacement(
    int kitId,
    PlacedSwatch placed, {
    String? partReference,
    String? sprue,
    int? swatchId,
  }) {
    return _db.transaction(() async {
      final partId = partReference == null
          ? null
          : await _parts.ensurePart(kitId, partReference, sprueName: sprue);
      await (_db.update(
        _db.placements,
      )..where((p) => p.id.equals(placed.placement.id))).write(
        PlacementsCompanion(
          partId: Value.absentIfNull(partId),
          swatchId: Value.absentIfNull(swatchId),
        ),
      );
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

  /// Removes a placement; its part stays declared.
  Future<void> deletePlacement(PlacedSwatch placed) => (_db.delete(
    _db.placements,
  )..where((p) => p.id.equals(placed.placement.id))).go();
}

final placementRepositoryProvider = Provider<PlacementRepository>(
  (ref) => PlacementRepository(ref.watch(databaseProvider)),
);

/// The placements of a kit.
final placementsProvider = StreamProvider.family<List<PlacedSwatch>, int>(
  (ref, kitId) => ref.watch(placementRepositoryProvider).watchPlacements(kitId),
);
