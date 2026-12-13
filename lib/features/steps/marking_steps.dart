import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'step_repository.dart';

/// Final marking of the manual (brick 10, docs/specs_decalques.md §3.3): a
/// page marked « Page de marquage » belongs, whole, to the marking step of
/// its scheme. One marking step per scheme, over one or more pages, each
/// covered by one whole-page zone; never numbered among the assembly steps,
/// and shown after them.

/// Thrown when a page that has assembly step zones is made a marking page:
/// Eric deletes them himself first (2026-12-13).
class PageHasStepsException implements Exception {
  const PageHasStepsException();
}

/// The whole page.
const ZoneRect wholePage = (left: 0, top: 0, width: 1, height: 1);

/// Name of a marking step: « Marquage final (B) », or « Marquage final »
/// for all schemes.
String markingName(String? scheme) =>
    scheme == null ? 'Marquage final' : 'Marquage final ($scheme)';

/// Short label of a marking page in a list: « marquage B ».
String markingPageLabel(String? scheme) =>
    scheme == null ? 'marquage, tous schémas' : 'marquage $scheme';

/// Schemes offered for a marking page: those of the palette, or A, B, C
/// when the palette has none (Eric, 2026-12-13). « Tous » comes on top.
List<String> markingSchemes(List<String> paletteSchemes) =>
    paletteSchemes.isEmpty ? const ['A', 'B', 'C'] : paletteSchemes;

/// Whether [pageId] belongs to a marking step.
Future<bool> isMarkingPage(AppDatabase db, int pageId) async {
  final rows =
      await (db.select(db.stepZones).join([
            innerJoin(
              db.buildSteps,
              db.buildSteps.id.equalsExp(db.stepZones.stepId),
            ),
          ])..where(
            db.stepZones.pageId.equals(pageId) &
                db.buildSteps.kind.equalsValue(StepKind.marking),
          ))
          .get();
  return rows.isNotEmpty;
}

/// Ids of the kit's marking pages.
Future<Set<int>> markingPageIds(AppDatabase db, int kitId) async {
  final rows =
      await (db.select(db.stepZones).join([
            innerJoin(
              db.buildSteps,
              db.buildSteps.id.equalsExp(db.stepZones.stepId),
            ),
          ])..where(
            db.buildSteps.kitId.equals(kitId) &
                db.buildSteps.kind.equalsValue(StepKind.marking),
          ))
          .get();
  return {for (final r in rows) r.readTable(db.stepZones).pageId};
}

/// Reads and writes the marking steps of a kit.
class MarkingRepository {
  const MarkingRepository(this._db);

  final AppDatabase _db;

  /// Marking steps with their zones, in the order of their first page.
  Stream<List<StepWithZones>> watchMarkingSteps(int kitId) {
    final query =
        _db.select(_db.buildSteps).join([
            leftOuterJoin(
              _db.stepZones,
              _db.stepZones.stepId.equalsExp(_db.buildSteps.id),
            ),
            leftOuterJoin(
              _db.manualPages,
              _db.manualPages.id.equalsExp(_db.stepZones.pageId),
            ),
          ])
          ..where(
            _db.buildSteps.kitId.equals(kitId) &
                _db.buildSteps.kind.equalsValue(StepKind.marking),
          )
          ..orderBy([
            OrderingTerm.asc(_db.manualPages.pageNumber),
            OrderingTerm.asc(_db.buildSteps.number),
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

  /// Makes [pageId] a marking page of [scheme] (null: all schemes): its
  /// whole page joins the marking step of that scheme, made if needed. A
  /// marking page changing scheme moves to the other step. Throws
  /// [PageHasStepsException] when the page has assembly step zones.
  Future<void> setPageMarking(int kitId, int pageId, {String? scheme}) {
    return _db.transaction(() async {
      final assembly =
          await (_db.select(_db.stepZones).join([
                innerJoin(
                  _db.buildSteps,
                  _db.buildSteps.id.equalsExp(_db.stepZones.stepId),
                ),
              ])..where(
                _db.stepZones.pageId.equals(pageId) &
                    _db.buildSteps.kind.equalsValue(StepKind.assembly),
              ))
              .get();
      if (assembly.isNotEmpty) throw const PageHasStepsException();

      final marking =
          await (_db.select(_db.buildSteps)..where(
                (s) =>
                    s.kitId.equals(kitId) &
                    s.kind.equalsValue(StepKind.marking),
              ))
              .get();
      var step = marking.where((s) => s.scheme == scheme).firstOrNull;
      final zone = await (_db.select(
        _db.stepZones,
      )..where((z) => z.pageId.equals(pageId))).getSingleOrNull();
      if (zone != null && zone.stepId == step?.id) return;

      if (step == null) {
        final numbers = [for (final s in marking) s.number];
        final number = numbers.isEmpty
            ? markingStepBase
            : numbers.reduce((a, b) => a > b ? a : b) + 1;
        final id = await _db
            .into(_db.buildSteps)
            .insert(
              BuildStepsCompanion.insert(
                kitId: kitId,
                number: number,
                kind: const Value(StepKind.marking),
                scheme: Value(scheme),
              ),
            );
        step = await (_db.select(
          _db.buildSteps,
        )..where((s) => s.id.equals(id))).getSingle();
      }
      if (zone != null) {
        await _leave(zone);
      }
      await _db
          .into(_db.stepZones)
          .insert(
            StepZonesCompanion.insert(
              stepId: step.id,
              pageId: pageId,
              left: wholePage.left,
              top: wholePage.top,
              width: wholePage.width,
              height: wholePage.height,
            ),
          );
      await _deleteEmptyMarkingSteps(kitId);
    });
  }

  /// [pageId] is no longer a marking page; a marking step left without a
  /// page goes.
  Future<void> clearPageMarking(int kitId, int pageId) {
    return _db.transaction(() async {
      final rows =
          await (_db.select(_db.stepZones).join([
                innerJoin(
                  _db.buildSteps,
                  _db.buildSteps.id.equalsExp(_db.stepZones.stepId),
                ),
              ])..where(
                _db.stepZones.pageId.equals(pageId) &
                    _db.buildSteps.kind.equalsValue(StepKind.marking),
              ))
              .get();
      for (final row in rows) {
        await _leave(row.readTable(_db.stepZones));
      }
      await _deleteEmptyMarkingSteps(kitId);
    });
  }

  /// Takes the page of [zone] out of its marking step, with the decals laid
  /// on that page.
  Future<void> _leave(StepZone zone) async {
    await (_db.delete(_db.decalPlacements)..where(
          (p) => p.stepId.equals(zone.stepId) & p.pageId.equals(zone.pageId),
        ))
        .go();
    await (_db.delete(_db.stepZones)..where((z) => z.id.equals(zone.id))).go();
  }

  Future<void> _deleteEmptyMarkingSteps(int kitId) async {
    final withZone = _db.selectOnly(_db.stepZones)
      ..addColumns([_db.stepZones.stepId]);
    await (_db.delete(_db.buildSteps)..where(
          (s) =>
              s.kitId.equals(kitId) &
              s.kind.equalsValue(StepKind.marking) &
              s.id.isNotInQuery(withZone),
        ))
        .go();
  }
}

final markingRepositoryProvider = Provider<MarkingRepository>(
  (ref) => MarkingRepository(ref.watch(databaseProvider)),
);

/// Marking steps of one kit, in the order of their first page.
final markingStepsProvider = StreamProvider.family<List<StepWithZones>, int>(
  (ref, kitId) => ref.watch(markingRepositoryProvider).watchMarkingSteps(kitId),
);
