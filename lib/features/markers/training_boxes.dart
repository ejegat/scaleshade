/// The boxes of a manual page for training the marker detector, taken from
/// what Eric entered while preparing the kit (brick 7e, spec 7): colour
/// marks and placed parts (7d), step numbers and frames the reading found
/// in his steps (7a), the colour table (7b). Boxes drawn on the former
/// markers screen (removed in ergonomics lot 2, table `PageMarkers` kept
/// read-only) add to them.
///
/// A page goes in the export when it was checked by hand on the former
/// markers screen, or when his entries cover it: it has steps, all checked
/// ("Étape vérifiée"), every placed part with its reference boxed, every
/// step starting on it with its number boxed, its colour table (if any)
/// without a row to check. A page with a colour table and no step is ready
/// when the table has no row left to check.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../steps/step_repository.dart' show ZoneRect;

/// Where a training box comes from.
enum TrainingSource {
  /// Drawn or checked on the former markers screen.
  drawn,

  /// A colour mark of the guided entry.
  colourMark,

  /// The printed reference of a placed part.
  placedPart,

  /// A step number or frame read in one of Eric's steps.
  reading,

  /// A mark of the colour table.
  colourTable,

  /// A step reference of the guided entry (ergonomics lot 7).
  stepLink,

  /// The printed marker of a decal laid with the "Décal" tool (brick 10b).
  decal,
}

typedef TrainingBox = ({MarkerKind kind, ZoneRect rect, TrainingSource source});

/// What a page brings to the training export, and what it lacks.
class PageTraining {
  const PageTraining({
    required this.pageId,
    required this.boxes,
    required this.checkedByHand,
    required this.steps,
    required this.uncheckedStepIds,
    required this.partsWithoutBox,
    required this.stepsWithoutNumber,
    required this.tableRows,
    required this.tableRowsToCheck,
  });

  final int pageId;

  /// Boxes to export: Eric's checked boxes, then the entries' boxes that do
  /// not repeat one of them.
  final List<TrainingBox> boxes;

  /// Marked "entièrement vérifiée" on the former markers screen.
  final bool checkedByHand;

  /// Steps with a zone on the page.
  final int steps;

  /// Steps with a zone on the page not checked yet (ids, so that a step
  /// over two pages counts once for the kit).
  final Set<int> uncheckedStepIds;

  int get stepsToCheck => uncheckedStepIds.length;

  /// Placed parts whose printed reference has no box (name shown).
  final List<String> partsWithoutBox;

  /// Steps starting on this page whose number has no box.
  final List<int> stepsWithoutNumber;

  /// Rows of the colour table printed on this page, and how many are to
  /// check.
  final int tableRows;
  final int tableRowsToCheck;

  /// The page has steps, and everything entered on it is checked and boxed.
  bool get coveredByEntries =>
      steps > 0 &&
      stepsToCheck == 0 &&
      partsWithoutBox.isEmpty &&
      stepsWithoutNumber.isEmpty &&
      tableRowsToCheck == 0;

  /// A colour table alone on the page, without a row to check.
  bool get tableChecked => steps == 0 && tableRows > 0 && tableRowsToCheck == 0;

  /// The page goes in the training export.
  bool get ready => checkedByHand || coveredByEntries || tableChecked;

  /// The page holds something to enter (steps or a colour table), or was
  /// checked by hand: it counts in a kit's pages to get ready. A cover or a
  /// decal page does not.
  bool get counted => steps > 0 || tableRows > 0 || checkedByHand;
}

/// The step numbers and frames the reading of a page found ([readingJson],
/// see `savePageReading`). On a Platz page the frames read are any thin
/// rectangles: only the Revell reading takes them for step frames.
List<({MarkerKind kind, ZoneRect rect})> readStepMarkers(String readingJson) {
  final json = jsonDecode(readingJson) as Map<String, dynamic>;
  ZoneRect rect(List<dynamic> b) => (
    left: (b[0] as num).toDouble(),
    top: (b[1] as num).toDouble(),
    width: (b[2] as num).toDouble(),
    height: (b[3] as num).toDouble(),
  );
  return [
    for (final m in json['stepMarks'] as List? ?? const [])
      (
        kind: MarkerKind.stepNumber,
        rect: rect((m as Map<String, dynamic>)['box'] as List),
      ),
    if (json['profile'] == 'Revell')
      for (final f in json['frames'] as List? ?? const [])
        (kind: MarkerKind.stepFrame, rect: rect(f as List)),
  ];
}

/// Intersection over union of two boxes.
double overlapRatio(ZoneRect a, ZoneRect b) {
  final w =
      math.min(a.left + a.width, b.left + b.width) - math.max(a.left, b.left);
  final h =
      math.min(a.top + a.height, b.top + b.height) - math.max(a.top, b.top);
  if (w <= 0 || h <= 0) return 0;
  final inter = w * h;
  return inter / (a.width * a.height + b.width * b.height - inter);
}

bool _centreIn(ZoneRect box, ZoneRect zone) {
  final x = box.left + box.width / 2;
  final y = box.top + box.height / 2;
  return x >= zone.left &&
      x <= zone.left + zone.width &&
      y >= zone.top &&
      y <= zone.top + zone.height;
}

ZoneRect _zoneRect(StepZone z) =>
    (left: z.left, top: z.top, width: z.width, height: z.height);

/// The training of every page of a kit, by page id.
Future<Map<int, PageTraining>> kitTraining(AppDatabase db, int kitId) async {
  final pages = await (db.select(
    db.manualPages,
  )..where((p) => p.kitId.equals(kitId))).get();
  final pageIds = [for (final p in pages) p.id];
  final pageNumber = {for (final p in pages) p.id: p.pageNumber};

  final zoneRows =
      await (db.select(db.stepZones).join([
            innerJoin(
              db.buildSteps,
              db.buildSteps.id.equalsExp(db.stepZones.stepId),
            ),
            // A marking page (brick 10) is not a step box: the whole page.
          ])..where(
            db.buildSteps.kitId.equals(kitId) &
                db.buildSteps.kind.equalsValue(StepKind.assembly),
          ))
          .get();
  final zonesByPage = <int, List<(StepZone, BuildStep)>>{};
  final firstPageOfStep = <int, int>{};
  for (final row in zoneRows) {
    final zone = row.readTable(db.stepZones);
    final step = row.readTable(db.buildSteps);
    zonesByPage.putIfAbsent(zone.pageId, () => []).add((zone, step));
    final first = firstPageOfStep[step.id];
    if (first == null ||
        (pageNumber[zone.pageId] ?? 0) < (pageNumber[first] ?? 0)) {
      firstPageOfStep[step.id] = zone.pageId;
    }
  }

  final markers = await (db.select(
    db.pageMarkers,
  )..where((m) => m.pageId.isIn(pageIds) & m.isProposed.not())).get();
  final marks = await (db.select(
    db.colourMarks,
  )..where((m) => m.pageId.isIn(pageIds))).get();
  final links = await (db.select(
    db.stepLinks,
  )..where((l) => l.pageId.isIn(pageIds))).get();
  final decals = await (db.select(
    db.decalPlacements,
  )..where((d) => d.pageId.isIn(pageIds))).get();
  final placedRows = await (db.select(db.placements).join([
    innerJoin(db.parts, db.parts.id.equalsExp(db.placements.partId)),
  ])..where(db.placements.pageId.isIn(pageIds))).get();
  final otherLabels = await (db.select(db.placementLabels).join([
    innerJoin(
      db.placements,
      db.placements.id.equalsExp(db.placementLabels.placementId),
    ),
    innerJoin(db.parts, db.parts.id.equalsExp(db.placements.partId)),
  ])..where(db.placements.pageId.isIn(pageIds))).get();
  final readings = await (db.select(
    db.pageReadings,
  )..where((r) => r.pageId.isIn(pageIds))).get();
  final tableRows = await (db.select(
    db.colourTableRows,
  )..where((r) => r.kitId.equals(kitId) & r.pageId.isIn(pageIds))).get();

  final result = <int, PageTraining>{};
  for (final page in pages) {
    final drawn = <TrainingBox>[
      for (final m in markers)
        if (m.pageId == page.id)
          (
            kind: m.kind,
            rect: (left: m.left, top: m.top, width: m.width, height: m.height),
            source: TrainingSource.drawn,
          ),
    ];
    final zones = zonesByPage[page.id] ?? const [];
    final entered = <TrainingBox>[
      for (final m in marks)
        if (m.pageId == page.id)
          (
            kind: MarkerKind.colourMarker,
            rect: (left: m.left, top: m.top, width: m.width, height: m.height),
            source: TrainingSource.colourMark,
          ),
      for (final l in links)
        if (l.pageId == page.id)
          (
            kind: MarkerKind.stepRef,
            rect: (left: l.left, top: l.top, width: l.width, height: l.height),
            source: TrainingSource.stepLink,
          ),
      for (final d in decals)
        if (d.pageId == page.id)
          (
            kind: MarkerKind.decalMarker,
            rect: (left: d.left, top: d.top, width: d.width, height: d.height),
            source: TrainingSource.decal,
          ),
    ];
    final partsWithoutBox = <String>[];
    for (final row in placedRows) {
      final p = row.readTable(db.placements);
      if (p.pageId != page.id) continue;
      if ((p.labelLeft, p.labelTop, p.labelWidth, p.labelHeight) case (
        final l?,
        final t?,
        final w?,
        final h?,
      )) {
        entered.add((
          kind: MarkerKind.partLabel,
          rect: (left: l, top: t, width: w, height: h),
          source: TrainingSource.placedPart,
        ));
      } else {
        partsWithoutBox.add(row.readTable(db.parts).reference);
      }
    }
    // Other prints of a placed part's reference.
    for (final row in otherLabels) {
      if (row.readTable(db.placements).pageId != page.id) continue;
      final l = row.readTable(db.placementLabels);
      if ((l.labelLeft, l.labelTop, l.labelWidth, l.labelHeight) case (
        final x?,
        final y?,
        final w?,
        final h?,
      )) {
        entered.add((
          kind: MarkerKind.partLabel,
          rect: (left: x, top: y, width: w, height: h),
          source: TrainingSource.placedPart,
        ));
      } else {
        partsWithoutBox.add(
          '${row.readTable(db.parts).reference} (autre repère)',
        );
      }
    }
    // Step numbers and frames read in Eric's steps.
    final reading = readings.where((r) => r.pageId == page.id).firstOrNull;
    if (reading != null) {
      for (final p in readStepMarkers(reading.resultJson)) {
        final inStep = switch (p.kind) {
          MarkerKind.stepNumber => zones.any(
            (z) => _centreIn(p.rect, _zoneRect(z.$1)),
          ),
          MarkerKind.stepFrame => zones.any(
            (z) => overlapRatio(p.rect, _zoneRect(z.$1)) >= 0.5,
          ),
          _ => false,
        };
        if (inStep) {
          entered.add((
            kind: p.kind,
            rect: p.rect,
            source: TrainingSource.reading,
          ));
        }
      }
    }
    final rows = [
      for (final r in tableRows)
        if (r.pageId == page.id) r,
    ];
    for (final r in rows) {
      if ((r.left, r.top, r.width, r.height, r.swatchId) case (
        final l?,
        final t?,
        final w?,
        final h?,
        _?,
      )) {
        entered.add((
          kind: MarkerKind.colourMarker,
          rect: (left: l, top: t, width: w, height: h),
          source: TrainingSource.colourTable,
        ));
      }
    }

    final boxes = [
      ...drawn,
      for (final e in entered)
        if (!drawn.any(
          (d) => d.kind == e.kind && overlapRatio(d.rect, e.rect) > 0.5,
        ))
          e,
    ];
    final numbers = [
      for (final b in boxes)
        if (b.kind == MarkerKind.stepNumber) b.rect,
    ];
    final stepsWithoutNumber = <int>[
      for (final (zone, step) in zones)
        if (firstPageOfStep[step.id] == page.id &&
            !numbers.any((n) => _centreIn(n, _zoneRect(zone))))
          step.number,
    ]..sort();
    result[page.id] = PageTraining(
      pageId: page.id,
      boxes: boxes,
      checkedByHand: page.verifiedAt != null,
      steps: zones.length,
      uncheckedStepIds: {
        for (final (zone, step) in zones)
          if (!zone.isVerified) step.id,
      },
      partsWithoutBox: partsWithoutBox..sort(),
      stepsWithoutNumber: stepsWithoutNumber,
      tableRows: rows.length,
      tableRowsToCheck: rows.where((r) => r.swatchId == null).length,
    );
  }
  return result;
}

/// [kitTraining], again whenever an entry it reads changes.
final kitTrainingProvider = StreamProvider.family<Map<int, PageTraining>, int>((
  ref,
  kitId,
) async* {
  final db = ref.watch(databaseProvider);
  yield await kitTraining(db, kitId);
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.manualPages,
      db.stepZones,
      db.buildSteps,
      db.pageMarkers,
      db.colourMarks,
      db.stepLinks,
      db.decalPlacements,
      db.placements,
      db.placementLabels,
      db.parts,
      db.pageReadings,
      db.colourTableRows,
    ]),
  )) {
    yield await kitTraining(db, kitId);
  }
});
