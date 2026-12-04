import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// A rectangle on a page, as fractions of the page size (0 to 1).
typedef ZoneRect = ({double left, double top, double width, double height});

/// An assembly step and its zones (one per page it covers).
class StepWithZones {
  const StepWithZones(this.step, this.zones);

  final BuildStep step;
  final List<StepZone> zones;
}

/// Thrown when a step already has a zone on the page where another one is
/// drawn: a step has at most one zone per page.
class ZoneExistsException implements Exception {
  const ZoneExistsException();
}

/// Reads and writes the steps of a kit's manual and their zones.
///
/// Step numbers always run 1, 2, 3… without gaps: every change that adds or
/// removes a step renumbers the others.
class StepRepository {
  const StepRepository(this._db);

  final AppDatabase _db;

  /// Steps in order, with their zones.
  Stream<List<StepWithZones>> watchSteps(int kitId) {
    final query =
        _db.select(_db.buildSteps).join([
            leftOuterJoin(
              _db.stepZones,
              _db.stepZones.stepId.equalsExp(_db.buildSteps.id),
            ),
          ])
          ..where(_db.buildSteps.kitId.equals(kitId))
          ..orderBy([
            OrderingTerm.asc(_db.buildSteps.number),
            OrderingTerm.asc(_db.stepZones.id),
          ]);
    return query.watch().map((rows) {
      final steps = <int, StepWithZones>{};
      for (final row in rows) {
        final step = row.readTable(_db.buildSteps);
        final entry = steps.putIfAbsent(step.id, () => StepWithZones(step, []));
        final zone = row.readTableOrNull(_db.stepZones);
        if (zone != null) entry.zones.add(zone);
      }
      return steps.values.toList();
    });
  }

  /// Creates a step after the last one, covering [rect] on [pageId].
  /// Returns the new zone's id.
  Future<int> addStep(int kitId, int pageId, ZoneRect rect) {
    return _db.transaction(() async {
      final steps = await _orderedStepIds(kitId);
      final stepId = await _db
          .into(_db.buildSteps)
          .insert(
            BuildStepsCompanion.insert(kitId: kitId, number: steps.length + 1),
          );
      return _insertZone(stepId, pageId, rect);
    });
  }

  /// Adds the zone of [stepId] on another page (a step over two pages).
  /// Throws [ZoneExistsException] when the step already has a zone there.
  /// Returns the new zone's id.
  Future<int> addZone(int stepId, int pageId, ZoneRect rect) {
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.stepZones,
      )..where((z) => z.stepId.equals(stepId) & z.pageId.equals(pageId))).get();
      if (existing.isNotEmpty) throw const ZoneExistsException();
      return _insertZone(stepId, pageId, rect);
    });
  }

  Future<int> _insertZone(int stepId, int pageId, ZoneRect rect) {
    return _db
        .into(_db.stepZones)
        .insert(
          StepZonesCompanion.insert(
            stepId: stepId,
            pageId: pageId,
            left: rect.left,
            top: rect.top,
            width: rect.width,
            height: rect.height,
          ),
        );
  }

  /// Marks a step as finished (or not) on the workbench.
  Future<void> setDone(int stepId, bool done) {
    return (_db.update(_db.buildSteps)..where((s) => s.id.equals(stepId)))
        .write(BuildStepsCompanion(isDone: Value(done)));
  }

  /// Moves or resizes a zone.
  Future<void> updateZone(int zoneId, ZoneRect rect) {
    return (_db.update(_db.stepZones)..where((z) => z.id.equals(zoneId))).write(
      StepZonesCompanion(
        left: Value(rect.left),
        top: Value(rect.top),
        width: Value(rect.width),
        height: Value(rect.height),
      ),
    );
  }

  /// Deletes a zone; its step goes too when it has no zone left.
  Future<void> deleteZone(StepZone zone) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.stepZones,
      )..where((z) => z.id.equals(zone.id))).go();
      final step = await (_db.select(
        _db.buildSteps,
      )..where((s) => s.id.equals(zone.stepId))).getSingle();
      await removeEmptySteps(_db, step.kitId);
    });
  }

  /// Deletes a step and all its zones.
  Future<void> deleteStep(BuildStep step) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.buildSteps,
      )..where((s) => s.id.equals(step.id))).go();
      await _renumber(step.kitId, await _orderedStepIds(step.kitId));
    });
  }

  /// Merges [other] into [keep]: its zones and placed colours join [keep]
  /// (zones on the same page become one rectangle around both) and it
  /// disappears.
  Future<void> mergeSteps(BuildStep keep, BuildStep other) {
    return _db.transaction(() async {
      final keepZones = await _zonesOf(keep.id);
      for (final zone in await _zonesOf(other.id)) {
        final same = keepZones.where((z) => z.pageId == zone.pageId);
        if (same.isEmpty) {
          await (_db.update(_db.stepZones)..where((z) => z.id.equals(zone.id)))
              .write(StepZonesCompanion(stepId: Value(keep.id)));
        } else {
          await updateZone(same.first.id, unionOf(same.first, zone));
        }
      }
      // The colours placed on the merged step follow it.
      await (_db.update(_db.placements)
            ..where((p) => p.stepId.equals(other.id)))
          .write(PlacementsCompanion(stepId: Value(keep.id)));
      await (_db.delete(
        _db.buildSteps,
      )..where((s) => s.id.equals(other.id))).go();
      await _renumber(keep.kitId, await _orderedStepIds(keep.kitId));
    });
  }

  /// Cuts a zone in two: [horizontal] cuts at the height [at] (top part
  /// stays with the step), otherwise at the abscissa [at] (left part stays).
  /// The other part becomes a new step just after, with the colours placed
  /// in it. [at] is a fraction of the page.
  Future<void> splitZone(
    StepZone zone, {
    required bool horizontal,
    required double at,
  }) {
    return _db.transaction(() async {
      final step = await (_db.select(
        _db.buildSteps,
      )..where((s) => s.id.equals(zone.stepId))).getSingle();
      final ZoneRect first, second;
      if (horizontal) {
        first = (
          left: zone.left,
          top: zone.top,
          width: zone.width,
          height: at - zone.top,
        );
        second = (
          left: zone.left,
          top: at,
          width: zone.width,
          height: zone.top + zone.height - at,
        );
      } else {
        first = (
          left: zone.left,
          top: zone.top,
          width: at - zone.left,
          height: zone.height,
        );
        second = (
          left: at,
          top: zone.top,
          width: zone.left + zone.width - at,
          height: zone.height,
        );
      }
      await updateZone(zone.id, first);
      final ids = await _orderedStepIds(step.kitId);
      // Temporary number out of the way; _renumber gives the real one.
      final newId = await _db
          .into(_db.buildSteps)
          .insert(
            BuildStepsCompanion.insert(kitId: step.kitId, number: -1000000),
          );
      await _insertZone(newId, zone.pageId, second);
      // Colours placed in the second part move to the new step.
      await (_db.update(_db.placements)..where(
            (p) =>
                p.stepId.equals(step.id) &
                p.pageId.equals(zone.pageId) &
                (horizontal
                    ? p.y.isBiggerOrEqualValue(at)
                    : p.x.isBiggerOrEqualValue(at)),
          ))
          .write(PlacementsCompanion(stepId: Value(newId)));
      ids.insert(ids.indexOf(step.id) + 1, newId);
      await _renumber(step.kitId, ids);
    });
  }

  /// Gives [step] the number [number] (1 to the step count); the steps in
  /// between shift by one.
  Future<void> setNumber(BuildStep step, int number) {
    return _db.transaction(() async {
      final ids = await _orderedStepIds(step.kitId);
      ids.remove(step.id);
      ids.insert((number - 1).clamp(0, ids.length), step.id);
      await _renumber(step.kitId, ids);
    });
  }

  Future<List<StepZone>> _zonesOf(int stepId) =>
      (_db.select(_db.stepZones)..where((z) => z.stepId.equals(stepId))).get();

  Future<List<int>> _orderedStepIds(int kitId) => orderedStepIds(_db, kitId);

  Future<void> _renumber(int kitId, List<int> ids) =>
      renumberSteps(_db, kitId, ids);
}

/// Smallest rectangle around two zones.
ZoneRect unionOf(StepZone a, StepZone b) {
  final left = min(a.left, b.left);
  final top = min(a.top, b.top);
  final right = max(a.left + a.width, b.left + b.width);
  final bottom = max(a.top + a.height, b.top + b.height);
  return (left: left, top: top, width: right - left, height: bottom - top);
}

/// Step ids of a kit in their current order.
Future<List<int>> orderedStepIds(AppDatabase db, int kitId) async {
  final steps =
      await (db.select(db.buildSteps)
            ..where((s) => s.kitId.equals(kitId))
            ..orderBy([(s) => OrderingTerm.asc(s.number)]))
          .get();
  return [for (final s in steps) s.id];
}

/// Numbers the steps 1, 2, 3… in the order of [ids].
Future<void> renumberSteps(AppDatabase db, int kitId, List<int> ids) async {
  // Numbers are unique per kit: move them out of the way first.
  for (final (i, id) in ids.indexed) {
    await (db.update(db.buildSteps)..where((s) => s.id.equals(id))).write(
      BuildStepsCompanion(number: Value(-(i + 1))),
    );
  }
  for (final (i, id) in ids.indexed) {
    await (db.update(db.buildSteps)..where((s) => s.id.equals(id))).write(
      BuildStepsCompanion(number: Value(i + 1)),
    );
  }
}

/// Deletes the steps left without any zone (after a page was deleted or
/// cropped) and renumbers the others.
Future<void> removeEmptySteps(AppDatabase db, int kitId) async {
  final steps = await (db.select(
    db.buildSteps,
  )..where((s) => s.kitId.equals(kitId))).get();
  for (final step in steps) {
    final zones = await (db.select(
      db.stepZones,
    )..where((z) => z.stepId.equals(step.id))).get();
    if (zones.isEmpty) {
      await (db.delete(db.buildSteps)..where((s) => s.id.equals(step.id))).go();
    }
  }
  await renumberSteps(db, kitId, await orderedStepIds(db, kitId));
}

final stepRepositoryProvider = Provider<StepRepository>(
  (ref) => StepRepository(ref.watch(databaseProvider)),
);

/// Steps of one kit, in order, with their zones.
final stepsProvider = StreamProvider.family<List<StepWithZones>, int>(
  (ref, kitId) => ref.watch(stepRepositoryProvider).watchSteps(kitId),
);
