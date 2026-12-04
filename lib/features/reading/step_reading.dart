/// Reads the step numbers of a whole manual and turns them into proposed
/// steps (brick 7a). Nothing goes through the network.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import 'marker_reader.dart';
import 'step_detection.dart';

/// Thrown when the reading is cancelled.
class ReadingCancelled implements Exception {
  const ReadingCancelled();
}

/// The plan read from a manual, with the page id of each page index.
class StepReadingResult {
  const StepReadingResult({required this.plan, required this.pageIds});

  final StepPlan plan;

  /// Page id by page index (position in the manual).
  final List<int> pageIds;

  /// The proposed steps as zones by page id, ready to be saved.
  List<Map<int, ({double left, double top, double width, double height})>>
  get stepsByPageId => [
    for (final step in plan.steps)
      {
        for (final MapEntry(key: index, value: rect) in step.zones.entries)
          pageIds[index]: rect,
      },
  ];
}

class StepReadingService {
  StepReadingService(this._db, this._store);

  final AppDatabase _db;
  final PhotoStore _store;

  /// Reads every page of [pages] (in manual order). [onProgress] gets the
  /// number of pages done; [isCancelled] is checked between pages.
  Future<StepReadingResult> read(
    List<ManualPage> pages, {
    required TextReader reader,
    StepMarkerProfile profile = StepMarkerProfile.platz,
    void Function(int done)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final temp = await getTemporaryDirectory();
    final sheetFile = File('${temp.path}/step_numbers_sheet.png');
    final found = <PageMarks>[];
    try {
      for (final (index, page) in pages.indexed) {
        if (isCancelled?.call() ?? false) throw const ReadingCancelled();
        final bytes = await _store.fileOf(page.imagePath).readAsBytes();
        final scan = await Isolate.run(() => scanPage(bytes, profile));
        var marks = const <StepMark>[];
        if (scan.sheet case final sheet?) {
          await sheetFile.writeAsBytes(sheet, flush: true);
          marks = marksOf(scan, await reader.read(sheetFile.path), index);
        }
        final frames = [for (final f in scan.frames) scan.fraction(f)];
        found.add(PageMarks(pageIndex: index, marks: marks, frames: frames));
        await _saveReading(page.id, profile, marks, frames);
        onProgress?.call(index + 1);
      }
    } finally {
      if (await sheetFile.exists()) await sheetFile.delete();
    }
    return StepReadingResult(
      plan: planSteps(found),
      pageIds: [for (final p in pages) p.id],
    );
  }

  /// Keeps what was read on the page (replacing an older reading).
  Future<void> _saveReading(
    int pageId,
    StepMarkerProfile profile,
    List<StepMark> marks,
    List<FracRect> frames,
  ) {
    final json = jsonEncode({
      'profile': profile.name,
      'stepMarks': [for (final m in marks) m.toJson()],
      'frames': [
        for (final f in frames) [f.left, f.top, f.width, f.height],
      ],
    });
    return _db.transaction(() async {
      await (_db.delete(
        _db.pageReadings,
      )..where((r) => r.pageId.equals(pageId))).go();
      await _db
          .into(_db.pageReadings)
          .insert(
            PageReadingsCompanion.insert(
              pageId: pageId,
              resultJson: json,
              readAt: Value(DateTime.now()),
            ),
          );
    });
  }
}

final stepReadingServiceProvider = FutureProvider<StepReadingService>(
  (ref) async => StepReadingService(
    ref.watch(databaseProvider),
    await ref.watch(photoStoreProvider.future),
  ),
);
