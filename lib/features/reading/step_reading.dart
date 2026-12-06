/// Reads the step numbers of a whole manual and turns them into proposed
/// steps (brick 7a). Nothing goes through the network.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import 'framed_steps.dart';
import 'marker_reader.dart';
import 'part_code_reading.dart' show savePageReading;
import 'step_detection.dart';

/// Thrown when the reading is cancelled.
class ReadingCancelled implements Exception {
  const ReadingCancelled();
}

/// The plan read from a manual, with the page id of each page index.
class StepReadingResult {
  const StepReadingResult({
    required this.plan,
    required this.pageIds,
    this.framed = false,
  });

  final StepPlan plan;

  /// Read as steps in frames (Revell).
  final bool framed;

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
    final framed = <FramedPage>[];
    try {
      for (final (index, page) in pages.indexed) {
        if (isCancelled?.call() ?? false) throw const ReadingCancelled();
        final bytes = await _store.fileOf(page.imagePath).readAsBytes();
        if (profile.framed) {
          framed.add(
            await _readFramed(page, index, bytes, profile, reader, sheetFile),
          );
          onProgress?.call(index + 1);
          continue;
        }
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
      plan: profile.framed ? planFramedSteps(framed) : planSteps(found),
      pageIds: [for (final p in pages) p.id],
      framed: profile.framed,
    );
  }

  /// Reads the framed steps of a page (Revell) and keeps what was read.
  Future<FramedPage> _readFramed(
    ManualPage page,
    int index,
    Uint8List bytes,
    StepMarkerProfile profile,
    TextReader reader,
    File sheetFile,
  ) async {
    final scan = await Isolate.run(() => scanFramedPage(bytes));
    var words = const <ReadWord>[];
    if (scan.sheet case final sheet?) {
      await sheetFile.writeAsBytes(sheet, flush: true);
      words = await reader.read(sheetFile.path);
    }
    var frames = framedMarks(scan, words);
    // A number missed on the sheet is read again alone.
    for (final (i, f) in frames.indexed) {
      if (f.number != null) continue;
      await sheetFile.writeAsBytes(scan.singles[i], flush: true);
      final n = singleNumber(await reader.read(sheetFile.path));
      if (n != null) {
        frames = [...frames]..[i] = (frame: f.frame, box: f.box, number: n);
      }
    }
    await _saveReading(
      page.id,
      profile,
      [
        for (final f in frames)
          if (f.number case final n?)
            StepMark(pageIndex: index, number: n, box: f.box),
      ],
      [for (final f in frames) f.frame],
    );
    return (pageIndex: index, frames: frames);
  }

  /// Keeps what was read on the page (replacing an older reading of the
  /// step numbers; the codes next to the parts stay).
  Future<void> _saveReading(
    int pageId,
    StepMarkerProfile profile,
    List<StepMark> marks,
    List<FracRect> frames,
  ) {
    return savePageReading(_db, pageId, {
      'profile': profile.name,
      'stepMarks': [for (final m in marks) m.toJson()],
      'frames': [
        for (final f in frames) [f.left, f.top, f.width, f.height],
      ],
    });
  }
}

final stepReadingServiceProvider = FutureProvider<StepReadingService>(
  (ref) async => StepReadingService(
    ref.watch(databaseProvider),
    await ref.watch(photoStoreProvider.future),
  ),
);
