/// What each kit brings to the training export, for the Apprentissage
/// screen (ergonomics lot 2): ready pages, and what is left to enter.
library;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'training_boxes.dart';

/// Notices advised for a first training of the detector (spec 7).
const advisedCompleteNotices = 10;

/// The training state of a kit's notice.
class KitTrainingSummary {
  const KitTrainingSummary({
    required this.kit,
    required this.pages,
    required this.countedPages,
    required this.pagesWithSteps,
    required this.readyPages,
    required this.stepsToCheck,
    required this.partsWithoutBox,
    required this.stepsWithoutNumber,
    required this.tableRowsToCheck,
  });

  final Kit kit;

  /// Every page of the notice.
  final int pages;

  /// Pages that hold steps or a colour table (see [PageTraining.counted]).
  final int countedPages;

  /// Pages with at least one step zone.
  final int pagesWithSteps;

  /// Pages that go in the export.
  final int readyPages;

  /// Steps not checked yet, each counted once.
  final int stepsToCheck;

  /// Placed parts whose printed reference has no box.
  final int partsWithoutBox;

  /// Steps whose number has no box.
  final int stepsWithoutNumber;

  /// Rows of the colour table not checked yet.
  final int tableRowsToCheck;

  /// The notice is not cut into steps yet (its colour table may be).
  bool get noSteps => pagesWithSteps == 0;

  /// The notice has steps, and every page holding something is ready.
  bool get complete => !noSteps && readyPages >= countedPages;

  /// The total shown after the ready pages: the counted pages, or every page
  /// while the notice is not cut into steps (the pages to count are not
  /// known yet).
  int get shownTotal => noSteps ? pages : countedPages;
}

/// Summarises the training of a kit's pages.
KitTrainingSummary summariseKit(
  Kit kit,
  int pages,
  Iterable<PageTraining> training,
) {
  var counted = 0;
  var withSteps = 0;
  var ready = 0;
  var parts = 0;
  var numbers = 0;
  var rows = 0;
  final unchecked = <int>{};
  for (final t in training) {
    if (t.counted) counted++;
    if (t.steps > 0) withSteps++;
    if (t.ready) ready++;
    parts += t.partsWithoutBox.length;
    numbers += t.stepsWithoutNumber.length;
    rows += t.tableRowsToCheck;
    unchecked.addAll(t.uncheckedStepIds);
  }
  return KitTrainingSummary(
    kit: kit,
    pages: pages,
    countedPages: counted,
    pagesWithSteps: withSteps,
    readyPages: ready,
    stepsToCheck: unchecked.length,
    partsWithoutBox: parts,
    stepsWithoutNumber: numbers,
    tableRowsToCheck: rows,
  );
}

/// The kits with a notice, in the export's order (kit id).
Future<List<KitTrainingSummary>> trainingOverview(AppDatabase db) async {
  final kits = await (db.select(
    db.kits,
  )..orderBy([(k) => OrderingTerm.asc(k.id)])).get();
  final pages = await db.select(db.manualPages).get();
  final result = <KitTrainingSummary>[];
  for (final kit in kits) {
    final count = pages.where((p) => p.kitId == kit.id).length;
    if (count == 0) continue;
    final training = await kitTraining(db, kit.id);
    result.add(summariseKit(kit, count, training.values));
  }
  return result;
}

/// [trainingOverview], again whenever an entry it reads changes.
final trainingOverviewProvider = StreamProvider<List<KitTrainingSummary>>((
  ref,
) async* {
  final db = ref.watch(databaseProvider);
  yield await trainingOverview(db);
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.kits,
      db.manualPages,
      db.stepZones,
      db.buildSteps,
      db.pageMarkers,
      db.colourMarks,
      db.placements,
      db.placementLabels,
      db.parts,
      db.pageReadings,
      db.colourTableRows,
    ]),
  )) {
    yield await trainingOverview(db);
  }
});
