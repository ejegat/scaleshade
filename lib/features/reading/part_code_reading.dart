/// Reads the colour codes printed next to the parts, page by page (brick
/// 7c). Nothing goes through the network; nothing of Eric's is changed:
/// what is read is kept with the page's reading, for a preview.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import '../placements/placement_repository.dart' show isLetterSprue;
import 'colour_table.dart';
import 'marker_reader.dart';
import 'part_codes.dart';
import 'step_reading.dart' show ReadingCancelled;

/// Thrown when the kit has no validated colour table to read against.
class NoColourTable implements Exception {
  const NoColourTable();
}

/// What a reading of the codes next to the parts found.
class PartCodeResult {
  const PartCodeResult({required this.pages, required this.marks});

  /// Pages read: those with a step zone.
  final int pages;

  /// Codes read, on every page.
  final List<CodeMark> marks;

  int get withPart => marks.where((m) => m.part != null).length;
  int get toAssign => marks.length - withPart;
}

class PartCodeReadingService {
  PartCodeReadingService(this._db, this._store);

  final AppDatabase _db;
  final PhotoStore _store;

  /// Pages of the kit holding a step zone, in manual order, with their
  /// zones.
  Future<List<({ManualPage page, List<StepZone> zones})>> pagesToRead(
    int kitId,
  ) async {
    final pages =
        await (_db.select(_db.manualPages)
              ..where((p) => p.kitId.equals(kitId))
              ..orderBy([(p) => OrderingTerm.asc(p.pageNumber)]))
            .get();
    final zones = await (_db.select(_db.stepZones).join([
      innerJoin(
        _db.buildSteps,
        _db.buildSteps.id.equalsExp(_db.stepZones.stepId),
      ),
    ])..where(_db.buildSteps.kitId.equals(kitId))).get();
    final byPage = <int, List<StepZone>>{};
    for (final row in zones) {
      final z = row.readTable(_db.stepZones);
      byPage.putIfAbsent(z.pageId, () => []).add(z);
    }
    return [
      for (final p in pages)
        if (byPage[p.id] case final z?) (page: p, zones: z),
    ];
  }

  /// The kit's rules for the reading: the validated table's codes and box
  /// size, and the declared sprues. Throws [NoColourTable] without a
  /// validated table.
  Future<PartCodeRules> rulesOf(int kitId, ColourCodeProfile profile) async {
    final rows = await (_db.select(
      _db.colourTableRows,
    )..where((r) => r.kitId.equals(kitId) & r.swatchId.isNotNull())).get();
    final labels = {
      for (final r in rows)
        if (r.code.isNotEmpty && (r.label ?? r.code).isNotEmpty)
          r.label ?? r.code: r.code,
    };
    if (labels.isEmpty) throw const NoColourTable();
    final heights = [for (final r in rows) ?r.height]..sort();
    final sprues = await (_db.select(
      _db.sprues,
    )..where((s) => s.kitId.equals(kitId))).get();
    return PartCodeRules(
      boxHeight: heights.isEmpty
          ? (profile.minHeight + profile.maxHeight) / 2
          : heights[heights.length ~/ 2],
      labels: labels,
      // Only sprues with a printed letter name parts ("B12").
      sprues: {
        for (final s in sprues)
          if (isLetterSprue(s.name)) s.name: s.partCount,
      },
    );
  }

  /// Reads every page of the kit holding a step zone. [onProgress] gets the
  /// number of pages done; [isCancelled] is checked between pages.
  Future<PartCodeResult> read(
    int kitId, {
    required TextReader reader,
    ColourCodeProfile profile = ColourCodeProfile.platz,
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final rules = await rulesOf(kitId, profile);
    final pages = await pagesToRead(kitId);
    final temp = await getTemporaryDirectory();
    final sheetFile = File('${temp.path}/part_codes_sheet.png');
    final all = <CodeMark>[];
    try {
      for (final (index, entry) in pages.indexed) {
        if (isCancelled?.call() ?? false) throw const ReadingCancelled();
        final file = _store.fileOf(entry.page.imagePath);
        final bytes = await file.readAsBytes();
        final words = await reader.read(file.path);
        final zones = [
          for (final z in entry.zones)
            (left: z.left, top: z.top, width: z.width, height: z.height),
        ];
        final scan = await Isolate.run(
          () => scanPartCodes(bytes, words, zones, rules),
        );
        var sheetWords = const <ReadWord>[];
        if (scan.sheet case final sheet?) {
          await sheetFile.writeAsBytes(sheet, flush: true);
          sheetWords = await reader.read(sheetFile.path);
        }
        final marks = codeMarks(scan, sheetWords, rules);
        all.addAll(marks);
        await savePageReading(_db, entry.page.id, {
          'codeMarks': [for (final m in marks) m.toJson()],
          // The part references found, kept to propose the markers of the
          // page (brick 7e).
          'partLabels': [
            for (final l in scan.labels)
              if (scan.fraction(l.box) case final b)
                [b.left, b.top, b.width, b.height],
          ],
        });
        onProgress?.call(index + 1, pages.length);
      }
    } finally {
      if (await sheetFile.exists()) await sheetFile.delete();
    }
    return PartCodeResult(pages: pages.length, marks: all);
  }
}

/// Stores [values] in the reading of a page, keeping what is already there
/// under other keys (the step numbers read in brick 7a).
Future<void> savePageReading(
  AppDatabase db,
  int pageId,
  Map<String, Object?> values,
) {
  return db.transaction(() async {
    final old = await (db.select(
      db.pageReadings,
    )..where((r) => r.pageId.equals(pageId))).getSingleOrNull();
    final json = <String, Object?>{
      if (old != null) ...(jsonDecode(old.resultJson) as Map<String, dynamic>),
      ...values,
    };
    await (db.delete(
      db.pageReadings,
    )..where((r) => r.pageId.equals(pageId))).go();
    await db
        .into(db.pageReadings)
        .insert(
          PageReadingsCompanion.insert(
            pageId: pageId,
            resultJson: jsonEncode(json),
            readAt: Value(DateTime.now()),
          ),
        );
  });
}

/// The codes read next to the parts, by page id, for a kit.
Stream<Map<int, List<CodeMark>>> watchCodeMarks(AppDatabase db, int kitId) {
  final query = db.select(db.pageReadings).join([
    innerJoin(
      db.manualPages,
      db.manualPages.id.equalsExp(db.pageReadings.pageId),
    ),
  ])..where(db.manualPages.kitId.equals(kitId));
  return query.watch().map((rows) {
    final result = <int, List<CodeMark>>{};
    for (final row in rows) {
      final reading = row.readTable(db.pageReadings);
      final json = jsonDecode(reading.resultJson) as Map<String, dynamic>;
      final marks = json['codeMarks'] as List?;
      if (marks == null) continue;
      result[reading.pageId] = [
        for (final m in marks) CodeMark.fromJson(m as Map<String, dynamic>),
      ];
    }
    return result;
  });
}

final partCodeReadingServiceProvider = FutureProvider<PartCodeReadingService>(
  (ref) async => PartCodeReadingService(
    ref.watch(databaseProvider),
    await ref.watch(photoStoreProvider.future),
  ),
);

final codeMarksProvider = StreamProvider.family<Map<int, List<CodeMark>>, int>(
  (ref, kitId) => watchCodeMarks(ref.watch(databaseProvider), kitId),
);
