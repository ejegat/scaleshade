import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'colour_table.dart';
import 'step_detection.dart';

/// A row read in the colour table, ready to be stored: the catalogue code
/// and the mark printed next to the parts ('' when not read).
typedef ReadTableRow = ({
  String code,
  String label,
  String? others,
  FracRect box,
});

/// The kit's colour table (brick 7b): rows read on the manual or added by
/// Eric, each becoming a palette swatch once validated.
///
/// A row without swatch is a proposal "à vérifier"; a new reading replaces
/// only those. Validated rows are Eric's and the reference of the reading
/// next to the parts.
class ColourTableRepository {
  const ColourTableRepository(this._db);

  final AppDatabase _db;

  /// Rows of the kit's table, in table order.
  Stream<List<ColourTableRow>> watchRows(int kitId) {
    return (_db.select(_db.colourTableRows)
          ..where((r) => r.kitId.equals(kitId))
          ..orderBy([(r) => OrderingTerm.asc(r.position)]))
        .watch();
  }

  /// The catalogue code for what Eric typed (see
  /// [ColourCodeProfile.normalise]).
  static String normalise(String input, ColourCodeProfile profile) =>
      profile.normalise(input);

  /// Stores a reading of the table on page [pageId]: the rows not checked
  /// yet are replaced; a code already checked only gets its box back.
  /// Returns how many rows are now waiting for a check.
  Future<int> saveReading(int kitId, int pageId, List<ReadTableRow> rows) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.colourTableRows,
      )..where((r) => r.kitId.equals(kitId) & r.swatchId.isNull())).go();
      // A row already checked is known by its printed mark (a letter
      // read again stays the same row even if its code was corrected).
      final checked = {
        for (final r in await _rows(kitId))
          if ((r.label ?? r.code).isNotEmpty) r.label ?? r.code: r,
      };
      var proposed = 0;
      for (final row in rows) {
        final box = ColourTableRowsCompanion(
          pageId: Value(pageId),
          left: Value(row.box.left),
          top: Value(row.box.top),
          width: Value(row.box.width),
          height: Value(row.box.height),
          otherCodes: Value(row.others),
        );
        final key = row.label.isNotEmpty ? row.label : row.code;
        final existing = key.isEmpty ? null : checked[key];
        if (existing != null) {
          await (_db.update(
            _db.colourTableRows,
          )..where((r) => r.id.equals(existing.id))).write(box);
          continue;
        }
        await _db
            .into(_db.colourTableRows)
            .insert(
              box.copyWith(
                kitId: Value(kitId),
                position: const Value(0),
                code: Value(row.code),
                label: Value(row.label),
              ),
            );
        proposed++;
      }
      await _renumber(kitId);
      return proposed;
    });
  }

  /// Corrects the code of a row not checked yet. When the manual prints
  /// the code itself (not a Revell letter), its printed mark follows:
  /// "C3" is printed "3".
  Future<void> setCode(
    ColourTableRow row,
    String code, [
    ColourCodeProfile? profile,
  ]) {
    return (_db.update(
      _db.colourTableRows,
    )..where((r) => r.id.equals(row.id))).write(
      ColourTableRowsCompanion(
        code: Value(code),
        label: profile == null || profile.hasLabels
            ? const Value.absent()
            : Value(_printedOf(code, profile)),
      ),
    );
  }

  /// Corrects the printed mark of a row not checked yet (a Revell letter).
  Future<void> setLabel(ColourTableRow row, String label) {
    return (_db.update(_db.colourTableRows)..where((r) => r.id.equals(row.id)))
        .write(ColourTableRowsCompanion(label: Value(label)));
  }

  /// Adds a row typed by Eric: it is his, so it goes to the palette at once.
  /// [label] is the mark printed next to the parts, when it is not the code.
  Future<void> addRow(
    int kitId,
    String code,
    ColourCodeProfile profile, {
    String? label,
  }) {
    return _db.transaction(() async {
      final id = await _db
          .into(_db.colourTableRows)
          .insert(
            ColourTableRowsCompanion.insert(
              kitId: kitId,
              position: 0,
              code: code,
              label: Value(label ?? _printedOf(code, profile)),
            ),
          );
      await validate(kitId, profile, rowId: id);
      await _renumber(kitId);
    });
  }

  /// Removes a row from the table. Its palette colour, if any, stays.
  Future<void> remove(ColourTableRow row) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.colourTableRows,
      )..where((r) => r.id.equals(row.id))).go();
      await _renumber(row.kitId);
    });
  }

  /// Puts back a row just removed (undo).
  Future<void> restore(ColourTableRow row) {
    return _db.transaction(() async {
      await _db.into(_db.colourTableRows).insert(row.toCompanion(true));
      await _renumber(row.kitId);
    });
  }

  /// Checks one row ([rowId]) or every row waiting: each becomes a palette
  /// colour, or joins the colour of the same code already in the palette.
  /// Rows whose code or letter was not read stay waiting. Returns how many colours
  /// were added to the palette.
  Future<int> validate(int kitId, ColourCodeProfile profile, {int? rowId}) {
    return _db.transaction(() async {
      // A code typed over a mark not read left the mark empty: when the
      // manual prints the code itself, the mark comes from the code.
      if (!profile.hasLabels) {
        for (final r in await _rows(kitId)) {
          if (r.swatchId == null && r.code.isNotEmpty && r.label == '') {
            await (_db.update(
              _db.colourTableRows,
            )..where((x) => x.id.equals(r.id))).write(
              ColourTableRowsCompanion(
                label: Value(_printedOf(r.code, profile)),
              ),
            );
          }
        }
      }
      final rows = [
        for (final r in await _rows(kitId))
          if (r.swatchId == null &&
              r.code.isNotEmpty &&
              (r.label == null || r.label!.isNotEmpty) &&
              (rowId == null || r.id == rowId))
            r,
      ];
      final swatches = await (_db.select(
        _db.paletteSwatches,
      )..where((s) => s.kitId.equals(kitId))).get();
      final byCode = {for (final s in swatches) s.manualCode: s.id};
      var number = swatches.fold(0, (m, s) => s.number > m ? s.number : m);
      var added = 0;
      for (final row in rows) {
        var swatchId = byCode[row.code];
        if (swatchId == null) {
          swatchId = await _db
              .into(_db.paletteSwatches)
              .insert(
                PaletteSwatchesCompanion.insert(
                  kitId: kitId,
                  number: ++number,
                  manualCode: row.code,
                  manualPaintId: Value(await _paintOf(row.code, profile)),
                ),
              );
          byCode[row.code] = swatchId;
          added++;
        }
        await (_db.update(_db.colourTableRows)
              ..where((r) => r.id.equals(row.id)))
            .write(ColourTableRowsCompanion(swatchId: Value(swatchId)));
      }
      return added;
    });
  }

  /// The mark printed for a code typed by hand: Mr. Color "C28" is printed
  /// "28"; other codes as they are.
  static String _printedOf(String code, ColourCodeProfile profile) =>
      profile.codePrefix.isNotEmpty && code.startsWith(profile.codePrefix)
      ? code.substring(profile.codePrefix.length)
      : code;

  /// The catalogue paint of a code: in the profile's brand first. A bare
  /// number belongs to the profile's brand only: Revell 99 is not Humbrol
  /// 99 (Revell not being in the catalogue yet, it then has no paint).
  Future<int?> _paintOf(String code, ColourCodeProfile profile) async {
    final query = _db.select(_db.paints).join([
      innerJoin(_db.brands, _db.brands.id.equalsExp(_db.paints.brandId)),
    ])..where(_db.paints.code.upper().equals(code.toUpperCase()));
    final found = await query.get();
    final ofBrand = found.where(
      (r) => r.readTable(_db.brands).name == profile.paintBrand,
    );
    final elsewhere = isBareNumber(code) ? null : found.firstOrNull;
    return (ofBrand.firstOrNull ?? elsewhere)?.readTable(_db.paints).id;
  }

  /// Whether a code is a bare number ("99"), which many brands share.
  static bool isBareNumber(String code) => RegExp(r'^[0-9]+$').hasMatch(code);

  Future<List<ColourTableRow>> _rows(int kitId) => (_db.select(
    _db.colourTableRows,
  )..where((r) => r.kitId.equals(kitId))).get();

  /// Table order: rows read on the manual by page, column (a table may
  /// have several) and height, then rows typed by hand in the order they
  /// were added.
  Future<void> _renumber(int kitId) async {
    final pageOrder = {
      for (final p in await (_db.select(
        _db.manualPages,
      )..where((p) => p.kitId.equals(kitId))).get())
        p.id: p.pageNumber,
    };
    final rows = await _rows(kitId);
    // Column of each read row on its page: lefts less than 8 % of the page
    // width apart share one.
    final column = <int, int>{};
    final byPage = <int, List<ColourTableRow>>{};
    for (final r in rows) {
      if (r.pageId != null && r.left != null) {
        byPage.putIfAbsent(r.pageId!, () => []).add(r);
      }
    }
    for (final pageRows in byPage.values) {
      final lefts = [for (final r in pageRows) r.left!]..sort();
      final starts = <double>[];
      for (final l in lefts) {
        if (starts.isEmpty || l - starts.last > 0.08) starts.add(l);
      }
      for (final r in pageRows) {
        column[r.id] = starts.lastIndexWhere((s) => s <= r.left! + 1e-9);
      }
    }
    int compare(ColourTableRow a, ColourTableRow b) {
      final aRead = column.containsKey(a.id), bRead = column.containsKey(b.id);
      if (aRead != bRead) return aRead ? -1 : 1;
      if (!aRead) return a.id.compareTo(b.id);
      final byPageNumber = (pageOrder[a.pageId] ?? 0).compareTo(
        pageOrder[b.pageId] ?? 0,
      );
      if (byPageNumber != 0) return byPageNumber;
      // Letters (Revell) go in alphabetical order, whatever the grid.
      final letter = RegExp(r'^[A-Z]$');
      if (letter.hasMatch(a.label ?? '') && letter.hasMatch(b.label ?? '')) {
        final byLetter = a.label!.compareTo(b.label!);
        if (byLetter != 0) return byLetter;
      }
      final byColumn = column[a.id]!.compareTo(column[b.id]!);
      if (byColumn != 0) return byColumn;
      return a.top!.compareTo(b.top!);
    }

    rows.sort(compare);
    for (final (i, r) in rows.indexed) {
      if (r.position != i + 1) {
        await (_db.update(_db.colourTableRows)..where((t) => t.id.equals(r.id)))
            .write(ColourTableRowsCompanion(position: Value(i + 1)));
      }
    }
  }
}

final colourTableRepositoryProvider = Provider<ColourTableRepository>(
  (ref) => ColourTableRepository(ref.watch(databaseProvider)),
);

final colourTableRowsProvider =
    StreamProvider.family<List<ColourTableRow>, int>(
      (ref, kitId) => ref.watch(colourTableRepositoryProvider).watchRows(kitId),
    );
