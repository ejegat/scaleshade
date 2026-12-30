import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import 'variant_data.dart' show shownColourId;

/// Ticks (or unticks) colours of placed parts as painted, in the scheme
/// shown at the workbench: a positive id is a colour of the original, a
/// negative one a colour set by a touch-up (`SchemeColours.partsOf`).
///
/// « Peinte » belongs to the part: all its colours ticked in one scheme, it
/// shows painted in the others. So unticking a colour unticks it in every
/// scheme that said the part was painted, and the part's other colours,
/// shown ticked because of them, are really ticked here.
Future<void> setPaintedColours(
  AppDatabase db,
  Iterable<int> colourIds,
  bool painted,
) => db.transaction(() async {
  final ids = colourIds.toSet();
  final original = await (db.select(
    db.placementColours,
  )..where((c) => c.id.isIn(ids.where((id) => id > 0)))).get();
  final touchedUp = await (db.select(
    db.variantPlacementColours,
  )..where((c) => c.id.isIn([for (final id in ids) -id]))).get();
  if (original.isNotEmpty) {
    await _setOriginal(
      db,
      {for (final c in original) c.id, ...await _paintedTogether(db, original)},
      original.map((c) => c.placementId).toSet(),
      painted,
    );
  }
  final overrides = {for (final c in touchedUp) c.variantPlacementId};
  for (final id in overrides) {
    final own = await (db.select(
      db.variantPlacements,
    )..where((p) => p.id.equals(id))).getSingle();
    final chosen = {
      for (final c in touchedUp)
        if (c.variantPlacementId == id) c.id,
    };
    if (!painted && await _untickOthers(db, own.placementId, except: id)) {
      await _tickVariant(
        db,
        (c) => c.variantPlacementId.equals(id) & c.id.isNotIn(chosen),
        true,
      );
    }
    await _tickVariant(db, (c) => c.id.isIn(chosen), painted);
  }
});

Future<void> _setOriginal(
  AppDatabase db,
  Set<int> chosen,
  Set<int> placementIds,
  bool painted,
) async {
  if (!painted) {
    for (final placementId in placementIds) {
      if (await _untickOthers(db, placementId, except: null)) {
        await _tick(
          db,
          (c) => c.placementId.equals(placementId) & c.id.isNotIn(chosen),
          true,
        );
      }
    }
  }
  await _tick(db, (c) => c.id.isIn(chosen), painted);
}

/// Colours of the same parts that the active variant turns into the same
/// colour as [colours]: they show as one, and are painted with it.
Future<Set<int>> _paintedTogether(
  AppDatabase db,
  List<PlacementColour> colours,
) async {
  final placement = await (db.select(
    db.placements,
  )..where((p) => p.id.equals(colours.first.placementId))).getSingle();
  final kit =
      await (db.select(db.kits).join([
            innerJoin(db.buildSteps, db.buildSteps.kitId.equalsExp(db.kits.id)),
          ])..where(db.buildSteps.id.equals(placement.stepId)))
          .map((row) => row.readTable(db.kits))
          .getSingle();
  final variantId = kit.activeVariantId;
  if (variantId == null) return const {};
  final targets = <int, Set<int>>{};
  for (final t in await (db.select(
    db.variantSwatchTargets,
  )..where((t) => t.variantId.equals(variantId))).get()) {
    targets
        .putIfAbsent(t.swatchId, () => {})
        .add(
          shownColourId(colourId: t.targetColourId, swatchId: t.targetSwatchId),
        );
  }
  Set<int> shown(int swatchId) => targets[swatchId] ?? {swatchId};
  final wanted = {
    for (final c in colours)
      for (final id in shown(c.swatchId)) (c.placementId, id),
  };
  final siblings =
      await (db.select(db.placementColours)..where(
            (c) => c.placementId.isIn({for (final c in colours) c.placementId}),
          ))
          .get();
  return {
    for (final c in siblings)
      if (shown(c.swatchId).any((id) => wanted.contains((c.placementId, id))))
        c.id,
  };
}

/// Unticks the colours of [placementId] in every scheme, other than the
/// touch-up [except] (null: than the original), where all are ticked.
/// Returns whether there was one.
Future<bool> _untickOthers(
  AppDatabase db,
  int placementId, {
  required int? except,
}) async {
  var any = false;
  if (except != null) {
    final colours = await (db.select(
      db.placementColours,
    )..where((c) => c.placementId.equals(placementId))).get();
    if (colours.isNotEmpty && colours.every((c) => c.isPainted)) {
      any = true;
      await _tick(db, (c) => c.placementId.equals(placementId), false);
    }
  }
  final others = await (db.select(
    db.variantPlacements,
  )..where((p) => p.placementId.equals(placementId))).get();
  for (final other in others) {
    if (other.id == except) continue;
    final colours = await (db.select(
      db.variantPlacementColours,
    )..where((c) => c.variantPlacementId.equals(other.id))).get();
    if (colours.isNotEmpty && colours.every((c) => c.isPainted)) {
      any = true;
      await _tickVariant(
        db,
        (c) => c.variantPlacementId.equals(other.id),
        false,
      );
    }
  }
  return any;
}

Future<void> _tick(
  AppDatabase db,
  Expression<bool> Function($PlacementColoursTable c) which,
  bool painted,
) => (db.update(
  db.placementColours,
)..where(which)).write(PlacementColoursCompanion(isPainted: Value(painted)));

Future<void> _tickVariant(
  AppDatabase db,
  Expression<bool> Function($VariantPlacementColoursTable c) which,
  bool painted,
) => (db.update(db.variantPlacementColours)..where(which)).write(
  VariantPlacementColoursCompanion(isPainted: Value(painted)),
);
