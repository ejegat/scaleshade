import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'marking_steps.dart';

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

/// Thrown when a step zone is drawn on a marking page (brick 10): the whole
/// page belongs to the final marking.
class MarkingPageException implements Exception {
  const MarkingPageException();
}

/// Reads and writes the steps of a kit's manual and their zones.
///
/// Step numbers always run 1, 2, 3… without gaps: every change that adds or
/// removes a step renumbers the others.
class StepRepository {
  const StepRepository(this._db);

  final AppDatabase _db;

  /// Assembly steps in order, with their zones. Marking steps (brick 10)
  /// are read by [watchMarkingSteps].
  Stream<List<StepWithZones>> watchSteps(int kitId) {
    final query =
        _db.select(_db.buildSteps).join([
            leftOuterJoin(
              _db.stepZones,
              _db.stepZones.stepId.equalsExp(_db.buildSteps.id),
            ),
          ])
          ..where(
            _db.buildSteps.kitId.equals(kitId) &
                _db.buildSteps.kind.equalsValue(StepKind.assembly),
          )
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

  /// Creates a step covering [rect] on [pageId], at its place in the
  /// manual: before the first step that comes after it in reading order
  /// (pages in order, then top to bottom, then left to right on a row).
  /// The following steps move up by one. Returns the new zone's id, the
  /// step's number and whether other steps were renumbered.
  Future<({int zoneId, int number, bool shifted})> addStep(
    int kitId,
    int pageId,
    ZoneRect rect,
  ) {
    return _db.transaction(() async {
      await _refuseMarkingPage(pageId);
      final ids = await _orderedStepIds(kitId);
      final index = await _placeOf(kitId, ids, pageId, rect);
      final stepId = await _db
          .into(_db.buildSteps)
          .insert(
            // Out of the way of the numbers used while renumbering.
            BuildStepsCompanion.insert(kitId: kitId, number: -(ids.length + 2)),
          );
      ids.insert(index, stepId);
      await _renumber(kitId, ids);
      final zoneId = await _insertZone(stepId, pageId, rect);
      return (
        zoneId: zoneId,
        number: index + 1,
        shifted: index < ids.length - 1,
      );
    });
  }

  /// Where a step drawn at [rect] on [pageId] goes among the steps [ids]
  /// (in order): the index of the first step that comes after it.
  Future<int> _placeOf(
    int kitId,
    List<int> ids,
    int pageId,
    ZoneRect rect,
  ) async {
    final pageNumbers = {
      for (final p in await (_db.select(
        _db.manualPages,
      )..where((p) => p.kitId.equals(kitId))).get())
        p.id: p.pageNumber,
    };
    final here = pageNumbers[pageId] ?? 0;
    final zonesByStep = <int, List<StepZone>>{};
    for (final z in await (_db.select(
      _db.stepZones,
    )..where((z) => z.stepId.isIn(ids))).get()) {
      zonesByStep.putIfAbsent(z.stepId, () => []).add(z);
    }

    /// Whether [z] is read after [rect].
    bool after(StepZone z) {
      final page = pageNumbers[z.pageId] ?? 0;
      if (page != here) return page > here;
      // Same row when they overlap over half the smaller height.
      final overlap =
          min(z.top + z.height, rect.top + rect.height) - max(z.top, rect.top);
      if (overlap > min(z.height, rect.height) / 2) return z.left > rect.left;
      return z.top > rect.top;
    }

    for (final (i, id) in ids.indexed) {
      // A step over two pages is placed by its first zone.
      final zones = zonesByStep[id] ?? const <StepZone>[];
      if (zones.isEmpty) continue;
      final first = zones.reduce(
        (a, b) => (pageNumbers[a.pageId] ?? 0) <= (pageNumbers[b.pageId] ?? 0)
            ? a
            : b,
      );
      if (after(first)) return i;
    }
    return ids.length;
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
      await _refuseMarkingPage(pageId);
      return _insertZone(stepId, pageId, rect);
    });
  }

  Future<void> _refuseMarkingPage(int pageId) async {
    if (await isMarkingPage(_db, pageId)) throw const MarkingPageException();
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
  Future<void> setDone(int stepId, bool done) => setStepsDone([stepId], done);

  /// Marks steps as finished (or not), in any order (ergonomics lot 8).
  Future<void> setStepsDone(Iterable<int> stepIds, bool done) {
    return (_db.update(_db.buildSteps)..where((s) => s.id.isIn(stepIds))).write(
      BuildStepsCompanion(isDone: Value(done)),
    );
  }

  /// Own assembly order (ergonomics lot 8): the sub-assembly starting at
  /// [startStepId] is built right after [afterStepId]; null puts it back in
  /// the manual's order. Checks on the places are [AssemblyOrder.placesFor].
  Future<void> setMountAfter(int startStepId, int? afterStepId) {
    return (_db.update(_db.buildSteps)..where((s) => s.id.equals(startStepId)))
        .write(BuildStepsCompanion(mountAfterStepId: Value(afterStepId)));
  }

  /// Every sub-assembly of the kit back in the manual's order. Returns the
  /// places cleared, by start step, for « Annuler ».
  Future<Map<int, int>> resetMountOrder(int kitId) {
    return _db.transaction(() async {
      final moved =
          await (_db.select(_db.buildSteps)..where(
                (s) => s.kitId.equals(kitId) & s.mountAfterStepId.isNotNull(),
              ))
              .get();
      await (_db.update(_db.buildSteps)..where((s) => s.kitId.equals(kitId)))
          .write(const BuildStepsCompanion(mountAfterStepId: Value(null)));
      return {for (final s in moved) s.id: s.mountAfterStepId!};
    });
  }

  /// Puts back the places cleared by [resetMountOrder].
  Future<void> restoreMountOrder(Map<int, int> places) {
    return _db.transaction(() async {
      for (final MapEntry(:key, :value) in places.entries) {
        await setMountAfter(key, value);
      }
    });
  }

  /// Moves or resizes a zone. A proposed zone becomes Eric's.
  Future<void> updateZone(int zoneId, ZoneRect rect) {
    return (_db.update(_db.stepZones)..where((z) => z.id.equals(zoneId))).write(
      StepZonesCompanion(
        left: Value(rect.left),
        top: Value(rect.top),
        width: Value(rect.width),
        height: Value(rect.height),
        isProposed: const Value(false),
      ),
    );
  }

  /// True when the kit has steps that are Eric's: a zone he drew or checked,
  /// or colours placed on it. The reading never replaces those.
  Future<bool> hasOwnSteps(int kitId) async {
    final own =
        await (_db.select(_db.stepZones).join([
              innerJoin(
                _db.buildSteps,
                _db.buildSteps.id.equalsExp(_db.stepZones.stepId),
              ),
            ])..where(
              _db.buildSteps.kitId.equals(kitId) &
                  _db.buildSteps.kind.equalsValue(StepKind.assembly) &
                  _db.stepZones.isProposed.equals(false),
            ))
            .get();
    if (own.isNotEmpty) return true;
    final placed = await (_db.select(_db.placements).join([
      innerJoin(
        _db.buildSteps,
        _db.buildSteps.id.equalsExp(_db.placements.stepId),
      ),
    ])..where(_db.buildSteps.kitId.equals(kitId))).get();
    if (placed.isNotEmpty) return true;
    // Colour marks, step references and sub-assemblies are Eric's too.
    final stepIds = _db.selectOnly(_db.buildSteps)
      ..addColumns([_db.buildSteps.id])
      ..where(_db.buildSteps.kitId.equals(kitId));
    final marked = await (_db.select(
      _db.colourMarks,
    )..where((m) => m.stepId.isInQuery(stepIds))).get();
    if (marked.isNotEmpty) return true;
    final linked = await (_db.select(
      _db.stepLinks,
    )..where((l) => l.stepId.isInQuery(stepIds))).get();
    if (linked.isNotEmpty) return true;
    final decals = await (_db.select(
      _db.decalPlacements,
    )..where((d) => d.stepId.isInQuery(stepIds))).get();
    if (decals.isNotEmpty) return true;
    final starts =
        await (_db.select(_db.buildSteps)..where(
              (s) => s.kitId.equals(kitId) & s.startsSubassembly.equals(true),
            ))
            .get();
    return starts.isNotEmpty;
  }

  /// Replaces the kit's steps by the ones the reading proposes (zones by page
  /// id), numbered 1, 2, 3… in order. Only for a kit without steps of its
  /// own (see [hasOwnSteps]). Returns the number of steps created.
  Future<int> replaceWithProposedSteps(
    int kitId,
    List<Map<int, ZoneRect>> steps,
  ) {
    return _db.transaction(() async {
      if (await hasOwnSteps(kitId)) {
        throw StateError('The kit has steps of its own');
      }
      await (_db.delete(_db.buildSteps)..where(
            (s) =>
                s.kitId.equals(kitId) & s.kind.equalsValue(StepKind.assembly),
          ))
          .go();
      // Marking pages (brick 10) keep the whole page to themselves.
      final marking = await markingPageIds(_db, kitId);
      final kept = [
        for (final zones in steps)
          {
            for (final e in zones.entries)
              if (!marking.contains(e.key)) e.key: e.value,
          },
      ]..removeWhere((zones) => zones.isEmpty);
      for (final (i, zones) in kept.indexed) {
        final stepId = await _db
            .into(_db.buildSteps)
            .insert(BuildStepsCompanion.insert(kitId: kitId, number: i + 1));
        for (final MapEntry(key: pageId, value: rect) in zones.entries) {
          await _db
              .into(_db.stepZones)
              .insert(
                StepZonesCompanion.insert(
                  stepId: stepId,
                  pageId: pageId,
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  height: rect.height,
                  isProposed: const Value(true),
                ),
              );
        }
      }
      return kept.length;
    });
  }

  /// Eric accepts the proposed zones of a step, or of the whole kit.
  Future<void> acceptProposed(int kitId, {int? stepId}) async {
    final steps =
        await (_db.select(_db.buildSteps)..where(
              (s) =>
                  s.kitId.equals(kitId) &
                  (stepId == null ? const Constant(true) : s.id.equals(stepId)),
            ))
            .get();
    await (_db.update(_db.stepZones)
          ..where((z) => z.stepId.isIn([for (final s in steps) s.id])))
        .write(const StepZonesCompanion(isProposed: Value(false)));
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

  /// Deletes a step and all its zones. Colours carried to it are painted
  /// after their own step instead.
  Future<void> deleteStep(BuildStep step) {
    return _db.transaction(() async {
      await releasePaintAfter(_db, [step.id]);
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
      // The parts placed and colours marked on the merged step follow it,
      // which is to be checked again.
      await (_db.update(_db.placements)
            ..where((p) => p.stepId.equals(other.id)))
          .write(PlacementsCompanion(stepId: Value(keep.id)));
      await (_db.update(_db.colourMarks)
            ..where((m) => m.stepId.equals(other.id)))
          .write(ColourMarksCompanion(stepId: Value(keep.id)));
      // Decals laid on it too (brick 10).
      await (_db.update(_db.decalPlacements)
            ..where((d) => d.stepId.equals(other.id)))
          .write(DecalPlacementsCompanion(stepId: Value(keep.id)));
      // Colours to paint after the merged step: after the one kept.
      await (_db.update(_db.placementColours)
            ..where((c) => c.paintAfterStepId.equals(other.id)))
          .write(PlacementColoursCompanion(paintAfterStepId: Value(keep.id)));
      await (_db.update(_db.colourMarks)
            ..where((m) => m.paintAfterStepId.equals(other.id)))
          .write(ColourMarksCompanion(paintAfterStepId: Value(keep.id)));
      // Step references (lot 7): those of the merged step join the one
      // kept, those taking it up take up the one kept; one that would take
      // up its own step goes.
      await (_db.update(_db.stepLinks)..where((l) => l.stepId.equals(other.id)))
          .write(StepLinksCompanion(stepId: Value(keep.id)));
      await (_db.update(_db.stepLinks)
            ..where((l) => l.fromStepId.equals(other.id)))
          .write(StepLinksCompanion(fromStepId: Value(keep.id)));
      await (_db.delete(
        _db.stepLinks,
      )..where((l) => l.stepId.equalsExp(l.fromStepId))).go();
      // The merged step starts a sub-assembly if the first of the two did,
      // built where the first one was (lot 8); those built after the
      // merged step are built after the one kept.
      final first = keep.number <= other.number ? keep : other;
      await (_db.update(
        _db.buildSteps,
      )..where((s) => s.id.equals(keep.id))).write(
        BuildStepsCompanion(
          startsSubassembly: Value(first.startsSubassembly),
          mountAfterStepId: Value(first.mountAfterStepId),
        ),
      );
      await (_db.update(_db.buildSteps)
            ..where((s) => s.mountAfterStepId.equals(other.id)))
          .write(BuildStepsCompanion(mountAfterStepId: Value(keep.id)));
      await (_db.update(_db.buildSteps)
            ..where((s) => s.mountAfterStepId.equalsExp(s.id)))
          .write(const BuildStepsCompanion(mountAfterStepId: Value(null)));
      await setStepVerified(keep.id, false);
      await (_db.delete(
        _db.buildSteps,
      )..where((s) => s.id.equals(other.id))).go();
      await acceptProposed(keep.kitId, stepId: keep.id);
      await _renumber(keep.kitId, await _orderedStepIds(keep.kitId));
    });
  }

  /// Marks every zone of a step as checked by Eric (brick 7d), or not.
  Future<void> setStepVerified(int stepId, bool verified) {
    return (_db.update(_db.stepZones)..where((z) => z.stepId.equals(stepId)))
        .write(StepZonesCompanion(isVerified: Value(verified)));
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
      // Colour marks too, by the centre of their box.
      final centre = horizontal
          ? _db.colourMarks.top + _db.colourMarks.height / const Constant(2.0)
          : _db.colourMarks.left + _db.colourMarks.width / const Constant(2.0);
      await (_db.update(_db.colourMarks)..where(
            (m) =>
                m.stepId.equals(step.id) &
                m.pageId.equals(zone.pageId) &
                centre.isBiggerOrEqualValue(at),
          ))
          .write(ColourMarksCompanion(stepId: Value(newId)));
      // Step references too (lot 7), by the centre of their box.
      final linkCentre = horizontal
          ? _db.stepLinks.top + _db.stepLinks.height / const Constant(2.0)
          : _db.stepLinks.left + _db.stepLinks.width / const Constant(2.0);
      await (_db.update(_db.stepLinks)..where(
            (l) =>
                l.stepId.equals(step.id) &
                l.pageId.equals(zone.pageId) &
                linkCentre.isBiggerOrEqualValue(at),
          ))
          .write(StepLinksCompanion(stepId: Value(newId)));
      // Decals too (brick 10), by the centre of their box.
      final decalCentre = horizontal
          ? _db.decalPlacements.top +
                _db.decalPlacements.height / const Constant(2.0)
          : _db.decalPlacements.left +
                _db.decalPlacements.width / const Constant(2.0);
      await (_db.update(_db.decalPlacements)..where(
            (d) =>
                d.stepId.equals(step.id) &
                d.pageId.equals(zone.pageId) &
                decalCentre.isBiggerOrEqualValue(at),
          ))
          .write(DecalPlacementsCompanion(stepId: Value(newId)));
      await setStepVerified(step.id, false);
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
      await acceptProposed(step.kitId, stepId: step.id);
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

/// Assembly step ids of a kit in their current order.
Future<List<int>> orderedStepIds(AppDatabase db, int kitId) async {
  final steps =
      await (db.select(db.buildSteps)
            ..where(
              (s) =>
                  s.kitId.equals(kitId) & s.kind.equalsValue(StepKind.assembly),
            )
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
/// cropped), marking steps included, and renumbers the assembly steps.
Future<void> removeEmptySteps(AppDatabase db, int kitId) async {
  final withZones = db.selectOnly(db.stepZones)
    ..addColumns([db.stepZones.stepId]);
  final empty = [
    for (final step
        in await (db.select(db.buildSteps)..where(
              (s) => s.kitId.equals(kitId) & s.id.isNotInQuery(withZones),
            ))
            .get())
      step.id,
  ];
  if (empty.isNotEmpty) {
    await releasePaintAfter(db, empty);
    await (db.delete(db.buildSteps)..where((s) => s.id.isIn(empty))).go();
  }
  await renumberSteps(db, kitId, await orderedStepIds(db, kitId));
}

final stepRepositoryProvider = Provider<StepRepository>(
  (ref) => StepRepository(ref.watch(databaseProvider)),
);

/// Assembly steps of one kit, in order, with their zones.
final stepsProvider = StreamProvider.family<List<StepWithZones>, int>(
  (ref, kitId) => ref.watch(stepRepositoryProvider).watchSteps(kitId),
);

/// Before [stepIds] are deleted: the colours and marks to paint after one
/// of them are painted after their own step instead (ergonomics lot 6), and
/// the sub-assemblies built after one of them go back to the manual's order
/// (lot 8). Rows placed on these steps go with them anyway.
Future<void> releasePaintAfter(AppDatabase db, List<int> stepIds) async {
  if (stepIds.isEmpty) return;
  final ids = stepIds.join(', ');
  await db.customUpdate(
    'UPDATE build_steps SET mount_after_step_id = NULL '
    'WHERE mount_after_step_id IN ($ids)',
    updates: {db.buildSteps},
  );
  await db.customUpdate(
    'UPDATE placement_colours SET paint_after_step_id = '
    '(SELECT p.step_id FROM placements p WHERE p.id = placement_id) '
    'WHERE paint_after_step_id IN ($ids)',
    updates: {db.placementColours},
  );
  await db.customUpdate(
    'UPDATE colour_marks SET paint_after_step_id = step_id '
    'WHERE paint_after_step_id IN ($ids)',
    updates: {db.colourMarks},
  );
}
