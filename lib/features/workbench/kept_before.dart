/// « Garder la peinture avant » (ergonomics lot 17c): the suggestions of
/// `session_suggestions.dart` Eric refused, and the change made when he
/// accepts one.
library;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../palette/scheme.dart';
import '../placements/placement_repository.dart';
import '../variants/variant_repository.dart';
import 'session_suggestions.dart';

/// Undoes what was just done.
typedef Undo = Future<void> Function();

class MountFirstRepository {
  MountFirstRepository(this._db);

  final AppDatabase _db;

  /// Refusals of a kit, every scheme.
  Stream<List<KeptPaintBefore>> watchKept(int kitId) =>
      (_db.select(_db.keptPaintsBefore).join([
            innerJoin(
              _db.buildSteps,
              _db.buildSteps.id.equalsExp(_db.keptPaintsBefore.stepId),
              useColumns: false,
            ),
          ])..where(_db.buildSteps.kitId.equals(kitId)))
          .map((row) => row.readTable(_db.keptPaintsBefore))
          .watch();

  /// Refuses [offer] for good in [scheme].
  Future<Undo> keepBefore(MountFirst offer, ResolvedScheme scheme) async {
    final variant = scheme.variant;
    final id = await _db
        .into(_db.keptPaintsBefore)
        .insert(
          KeptPaintsBeforeCompanion.insert(
            stepId: offer.end,
            wholeSubassembly: Value(offer.isSubassembly),
            variantId: Value(variant?.id),
            scheme: Value(variant == null ? scheme.scheme : null),
          ),
        );
    return () =>
        (_db.delete(_db.keptPaintsBefore)..where((k) => k.id.equals(id))).go();
  }

  /// Accepts [offer]: its colours painted before assembly are painted after
  /// its last step, in the variant only when [scheme] is one.
  Future<Undo> mountFirst(MountFirst offer, ResolvedScheme scheme) async {
    if (scheme.variant case final variant?) {
      final variants = VariantRepository(_db);
      final before = await variants.paintAfter(
        variant.id,
        offer.placements,
        offer.swatchId,
        offer.end,
      );
      return () => variants.restore(before);
    }
    final placements = PlacementRepository(_db);
    final before = await placements.setColoursPaintAfter(
      offer.colours,
      offer.end,
    );
    return () => placements.restorePaintAfter(before);
  }
}

/// Whether [offer] was refused in [scheme].
bool isKeptBefore(
  List<KeptPaintBefore> kept,
  MountFirst offer,
  ResolvedScheme scheme,
) => kept.any(
  (k) =>
      k.stepId == offer.end &&
      k.wholeSubassembly == offer.isSubassembly &&
      k.variantId == scheme.variant?.id &&
      (scheme.variant != null || k.scheme == scheme.scheme),
);

final mountFirstRepositoryProvider = Provider<MountFirstRepository>(
  (ref) => MountFirstRepository(ref.watch(databaseProvider)),
);

final keptBeforeProvider = StreamProvider.family<List<KeptPaintBefore>, int>(
  (ref, kitId) => ref.watch(mountFirstRepositoryProvider).watchKept(kitId),
);
