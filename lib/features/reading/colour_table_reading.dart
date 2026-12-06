/// Reads a manual's colour table and stores its rows "à vérifier" (brick
/// 7b). Nothing goes through the network.
library;

import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import 'colour_table.dart';
import 'colour_table_repository.dart';
import 'flag_table.dart';
import 'marker_reader.dart';
import 'step_reading.dart' show ReadingCancelled;

/// What a reading of the colour table found.
class ColourTableResult {
  const ColourTableResult({
    required this.page,
    required this.rows,
    required this.gapsAfter,
    required this.proposed,
  });

  /// The page the table is printed on.
  final ManualPage page;

  /// Rows read, in table order; a code or label not read is ''.
  final List<ReadTableRow> rows;

  /// Indexes of the rows after which one seems to be missing.
  final List<int> gapsAfter;

  /// Rows now waiting for Eric's check.
  final int proposed;

  int get unread => rows.where((r) => r.code.isEmpty || r.label.isEmpty).length;
}

class ColourTableReadingService {
  ColourTableReadingService(this._repo, this._store);

  final ColourTableRepository _repo;
  final PhotoStore _store;

  /// Looks for the colour table in [pages] (in manual order) and reads it:
  /// the first page holding one. Null when no page does. [onProgress] gets
  /// the number of pages looked at; [isCancelled] is checked between pages.
  Future<ColourTableResult?> read(
    int kitId,
    List<ManualPage> pages, {
    required TextReader reader,
    ColourCodeProfile profile = ColourCodeProfile.platz,
    void Function(int done)? onProgress,
    bool Function()? isCancelled,
  }) async {
    for (final (index, page) in pages.indexed) {
      if (isCancelled?.call() ?? false) throw const ReadingCancelled();
      final rows = switch (profile.style) {
        CodeStyle.boxedNumbers => await _readBoxed(page, reader, profile),
        // Codes written out are everywhere in a Tamiya manual: a table is a
        // page with several, unless Eric chose the page himself.
        CodeStyle.writtenCodes => await _readWritten(
          page,
          reader,
          minRows: pages.length == 1 ? 1 : minTableRows,
        ),
        CodeStyle.letterFlags => await _readFlags(page, reader),
      };
      onProgress?.call(index + 1);
      if (rows == null) continue;
      final proposed = await _repo.saveReading(kitId, page.id, rows.rows);
      return ColourTableResult(
        page: page,
        rows: rows.rows,
        gapsAfter: rows.gapsAfter,
        proposed: proposed,
      );
    }
    return null;
  }

  /// A table of numbers in black boxes (Platz): found by image analysis,
  /// the numbers read on a contact sheet.
  Future<({List<ReadTableRow> rows, List<int> gapsAfter})?> _readBoxed(
    ManualPage page,
    TextReader reader,
    ColourCodeProfile profile,
  ) async {
    final file = _store.fileOf(page.imagePath);
    final bytes = await file.readAsBytes();
    final scan = await Isolate.run(() => scanColourTable(bytes, profile));
    if (scan == null) return null;
    final temp = await getTemporaryDirectory();
    final sheetFile = File('${temp.path}/colour_codes_sheet.png');
    try {
      await sheetFile.writeAsBytes(scan.sheet, flush: true);
      final sheetWords = await reader.read(sheetFile.path);
      final pageWords = await reader.read(file.path);
      return (
        rows: [
          for (final r in tableRows(scan, sheetWords, pageWords))
            (
              code: r.number == null ? '' : profile.catalogueCode(r.number!),
              label: r.number == null ? '' : '${r.number}',
              others: r.others,
              box: r.box,
            ),
        ],
        gapsAfter: scan.gapsAfter,
      );
    } finally {
      if (await sheetFile.exists()) await sheetFile.delete();
    }
  }

  /// A table of letters in flags (Revell): the flags found by image
  /// analysis, their letters and the codes under them read on a sheet of
  /// the enlarged rows.
  Future<({List<ReadTableRow> rows, List<int> gapsAfter})?> _readFlags(
    ManualPage page,
    TextReader reader,
  ) async {
    final bytes = await _store.fileOf(page.imagePath).readAsBytes();
    final scan = await Isolate.run(() => scanFlagTable(bytes));
    if (scan == null) return null;
    final temp = await getTemporaryDirectory();
    final sheetFile = File('${temp.path}/colour_flags_sheet.png');
    try {
      await sheetFile.writeAsBytes(scan.sheet, flush: true);
      final sheetWords = await reader.read(sheetFile.path);
      return (
        rows: [
          for (final r in flagTableRows(
            scan.flags,
            scan.pageWords(sheetWords),
            scan.width,
            scan.height,
            letters: scan.lettersFrom(sheetWords),
          ))
            (code: r.code!, label: r.label!, others: r.others, box: r.box),
        ],
        gapsAfter: const <int>[],
      );
    } finally {
      if (await sheetFile.exists()) await sheetFile.delete();
    }
  }

  /// A table of codes written out (Tamiya): the page's text, read at once.
  Future<({List<ReadTableRow> rows, List<int> gapsAfter})?> _readWritten(
    ManualPage page,
    TextReader reader, {
    required int minRows,
  }) async {
    final file = _store.fileOf(page.imagePath);
    var (width, height) = (page.imageWidth, page.imageHeight);
    if (width == 0 || height == 0) {
      final bytes = await file.readAsBytes();
      final size = img.findDecoderForData(bytes)?.startDecode(bytes);
      if (size == null) return null;
      (width, height) = (size.width, size.height);
    }
    final words = await reader.read(file.path);
    final rows = writtenRows(writtenCodes(words), width, height);
    if (rows.length < minRows) return null;
    return (
      rows: [
        for (final r in rows)
          (code: r.code!, label: r.code!, others: r.others, box: r.box),
      ],
      gapsAfter: const <int>[],
    );
  }
}

final colourTableReadingServiceProvider =
    FutureProvider<ColourTableReadingService>(
      (ref) async => ColourTableReadingService(
        ref.watch(colourTableRepositoryProvider),
        await ref.watch(photoStoreProvider.future),
      ),
    );
