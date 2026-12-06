import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/reading/colour_table.dart';
import 'package:scaleshade/features/reading/colour_table_repository.dart';
import 'package:scaleshade/features/reading/marker_reader.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';
import 'package:scaleshade/features/reading/step_detection.dart';

/// A white page with a colour table: a column of black code boxes (white
/// digit inside), one row every 30 px from y = 300. Row 3's box touches a
/// table line, so it merges with it; row 5 has no box.
img.Image tablePage() {
  final page = img.Image(width: 1000, height: 1400)
    ..clear(img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);
  final white = img.ColorRgb8(255, 255, 255);
  for (var row = 0; row < 9; row++) {
    if (row == 5) continue;
    final y = 300 + row * 30;
    img.fillRect(page, x1: 100, y1: y, x2: 121, y2: y + 17, color: black);
    img.fillRect(page, x1: 108, y1: y + 4, x2: 112, y2: y + 13, color: white);
    // The row's paint name, further right.
    img.fillRect(page, x1: 200, y1: y + 6, x2: 320, y2: y + 10, color: black);
  }
  // A table line running into row 3's box.
  img.drawLine(page, x1: 60, y1: 390, x2: 900, y2: 390, color: black);
  return page;
}

void main() {
  group('colour table detection', () {
    test('the column of code boxes is found, completed, with its gap', () {
      final page = PageBitmap.fromImage(tablePage());
      final boxes = findFilledBoxes(
        page,
        findBlobs(page),
        minHeight: ColourCodeProfile.platz.minHeight,
        maxHeight: ColourCodeProfile.platz.maxHeight,
        minAspect: 0.5,
        maxAspect: 1.8,
        fullSides: 2,
      );
      final found = findCodeColumn(boxes)!;
      final column = completeColumn(page, found.boxes);
      expect(
        [for (final b in column.boxes) b.top],
        [300, 330, 360, 390, 420, 480, 510, 540],
      );
      // One row is missing after the fifth box (row 4).
      expect(column.gapsAfter, [4]);
    });

    test('a page without a table has none', () {
      final page = img.Image(width: 1000, height: 1400)
        ..clear(img.ColorRgb8(255, 255, 255));
      img.fillRect(
        page,
        x1: 100,
        y1: 300,
        x2: 121,
        y2: 317,
        color: img.ColorRgb8(0, 0, 0),
      );
      expect(
        scanColourTable(img.encodePng(page), ColourCodeProfile.platz),
        isNull,
      );
    });

    test('codes of other ranges are read on the row', () {
      final box = Blob(100, 300, 121, 317, 300);
      ReadWord word(String text, double left, double top) =>
          (text: text, box: Rect.fromLTWH(left, top, 40, 14));
      final words = [
        word('Flat', 200, 302),
        word('black', 250, 302),
        word('H12', 400, 303),
        word('1749', 500, 301),
        word('H99', 400, 360), // next row
        word('H5', 40, 302), // left of the box
      ];
      expect(otherCodes(box, words), 'H12 · 1749');
      expect(otherCodes(box, words.take(2).toList()), isNull);
    });

    test('Tamiya codes are read column by column', () {
      ReadWord word(String text, double left, double top) =>
          (text: text, box: Rect.fromLTWH(left, top, 20.0 * text.length, 24));
      // Three columns as on a Tamiya "Paints required" block; read in a
      // jumbled order, with a code split in two words and an O for a 0.
      final words = [
        word('X-7', 520, 1730),
        word('TS-100●ブライト', 10, 1700),
        word('X-1', 520, 1700),
        word('TS-29●セミグロス', 10, 1790),
        word('(X-18)', 10, 1815),
        word('XF-', 980, 1760),
        word('16', 1040, 1760),
        word('X-27', 980, 1700),
        word('XF-1O', 980, 1730),
        word('Black', 600, 1700),
      ];
      final rows = writtenRows(writtenCodes(words), 1480, 2400);
      expect(
        [for (final r in rows) r.code],
        ['TS-100', 'TS-29', 'X-1', 'X-7', 'X-27', 'XF-10', 'XF-16'],
      );
      expect(rows[1].others, 'X-18');
      expect(rows.first.box.left, closeTo(10 / 1480, 1e-9));
    });

    test('Tamiya codes typed by hand get their dash', () {
      const tamiya = ColourCodeProfile.tamiya;
      expect(tamiya.normalise('xf16'), 'XF-16');
      expect(tamiya.normalise(' X 18 '), 'X-18');
      expect(tamiya.normalise('TS-100'), 'TS-100');
      expect(
        ColourCodeProfile.forManufacturer('Tamiya'),
        ColourCodeProfile.tamiya,
      );
      expect(
        ColourCodeProfile.forManufacturer('Nunu Model'),
        ColourCodeProfile.platz,
      );
    });

    test('profile codes take the Mr. Color prefix', () {
      expect(ColourCodeProfile.platz.catalogueCode(28), 'C28');
      expect(
        ColourTableRepository.normalise(' 28 ', ColourCodeProfile.platz),
        'C28',
      );
      expect(
        ColourTableRepository.normalise('c33', ColourCodeProfile.platz),
        'C33',
      );
    });
  });

  group('colour table repository', () {
    late AppDatabase db;
    late ColourTableRepository repo;
    late int kitId;
    late int pageId;
    const profile = ColourCodeProfile.platz;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = ColourTableRepository(db);
      kitId = await KitRepository(db).addKit(
        name: 'BMW M3',
        manufacturer: 'NuNu',
        reference: 'PN24001',
        scale: '1/24',
        status: KitStatus.inProgress,
      );
      pageId = await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: 1,
              imagePath: 'manual_pages/p1.jpg',
            ),
          );
    });
    tearDown(() => db.close());

    FracRect at(double top) =>
        (left: 0.1, top: top, width: 0.02, height: 0.012);

    Future<List<ColourTableRow>> rows() => repo.watchRows(kitId).first;
    Future<List<PaletteSwatch>> swatches() => (db.select(
      db.paletteSwatches,
    )..where((s) => s.kitId.equals(kitId))).get();

    test('a reading proposes rows, validation makes swatches', () async {
      final proposed = await repo.saveReading(kitId, pageId, [
        (code: 'C28', label: '28', others: 'H12', box: at(0.3)),
        (code: 'C999', label: '999', others: null, box: at(0.32)),
        (code: '', label: '', others: null, box: at(0.34)),
      ]);
      expect(proposed, 3);
      expect([for (final r in await rows()) r.code], ['C28', 'C999', '']);

      final added = await repo.validate(kitId, profile);
      expect(added, 2);
      final list = await swatches();
      expect([for (final s in list) s.manualCode], ['C28', 'C999']);
      expect([for (final s in list) s.number], [1, 2]);
      // C28 is in the starter catalogue (Mr. Color), C999 is not.
      expect(list.first.manualPaintId, isNotNull);
      expect(list.last.manualPaintId, isNull);
      // The code not read stays waiting.
      final waiting = (await rows()).where((r) => r.swatchId == null);
      expect(waiting.single.code, '');
    });

    test('a new reading keeps checked rows and replaces the others', () async {
      await repo.saveReading(kitId, pageId, [
        (code: 'C28', label: '28', others: null, box: at(0.3)),
        (code: 'C33', label: '33', others: null, box: at(0.32)),
      ]);
      final first = (await rows()).first;
      await repo.validate(kitId, profile, rowId: first.id);

      final proposed = await repo.saveReading(kitId, pageId, [
        (code: 'C28', label: '28', others: 'H12', box: at(0.31)),
        (code: 'C47', label: '47', others: null, box: at(0.33)),
      ]);
      expect(proposed, 1);
      final list = await rows();
      expect([for (final r in list) r.code], ['C28', 'C47']);
      expect(list.first.swatchId, isNotNull);
      expect(list.first.top, 0.31);
      expect(list.first.otherCodes, 'H12');
    });

    test('a code already in the palette joins its swatch', () async {
      await db
          .into(db.paletteSwatches)
          .insert(
            PaletteSwatchesCompanion.insert(
              kitId: kitId,
              number: 1,
              manualCode: 'C28',
              manualPaintId: const Value(null),
            ),
          );
      await repo.saveReading(kitId, pageId, [
        (code: 'C28', label: '28', others: null, box: at(0.3)),
      ]);
      expect(await repo.validate(kitId, profile), 0);
      expect(await swatches(), hasLength(1));
      expect((await rows()).single.swatchId, (await swatches()).single.id);
    });

    test('a row added by hand goes to the palette, after read rows', () async {
      await repo.saveReading(kitId, pageId, [
        (code: 'C28', label: '28', others: null, box: at(0.3)),
      ]);
      await repo.addRow(kitId, 'C61', profile);
      final list = await rows();
      expect([for (final r in list) r.code], ['C28', 'C61']);
      expect(list.last.swatchId, isNotNull);
      expect(list.first.swatchId, isNull);

      // Removing it leaves its swatch; undo puts it back.
      await repo.remove(list.last);
      expect(await rows(), hasLength(1));
      expect(await swatches(), hasLength(1));
      await repo.restore(list.last);
      expect([for (final r in await rows()) r.code], ['C28', 'C61']);
    });

    test('a table in columns keeps the column order', () async {
      FracRect cell(double left, double top) =>
          (left: left, top: top, width: 0.03, height: 0.01);
      await repo.saveReading(kitId, pageId, [
        (code: 'X-1', label: 'X-1', others: null, box: cell(0.35, 0.70)),
        (code: 'TS-100', label: 'TS-100', others: null, box: cell(0.01, 0.70)),
        (code: 'X-7', label: 'X-7', others: null, box: cell(0.35, 0.72)),
        (code: 'TS-76', label: 'TS-76', others: null, box: cell(0.012, 0.73)),
      ]);
      expect(
        [for (final r in await rows()) r.code],
        ['TS-100', 'TS-76', 'X-1', 'X-7'],
      );
    });
  });

  group('colour table repository, Revell', () {
    late AppDatabase db;
    late ColourTableRepository repo;
    late int kitId;
    late int pageId;
    const profile = ColourCodeProfile.revell;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = ColourTableRepository(db);
      kitId = await KitRepository(db).addKit(
        name: 'Shelby GT 350 H',
        manufacturer: 'Revell',
        reference: '07242',
        scale: '1/24',
        status: KitStatus.inProgress,
      );
      pageId = await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: 4,
              imagePath: 'manual_pages/p4.jpg',
            ),
          );
    });
    tearDown(() => db.close());

    FracRect at(double left, double top) =>
        (left: left, top: top, width: 0.04, height: 0.016);
    Future<List<ColourTableRow>> rows() => repo.watchRows(kitId).first;

    test('letters keep their order, a mix and a Revell code stay out of the '
        'catalogue', () async {
      await repo.saveReading(kitId, pageId, [
        // A grid read row by row: A, B, then G under A.
        (
          code: '302 + 378 (50/50)',
          label: 'J',
          others: null,
          box: at(0.6, 0.3),
        ),
        (code: '11', label: 'A', others: null, box: at(0.1, 0.1)),
        (code: '7', label: 'G', others: null, box: at(0.1, 0.3)),
        (code: '302', label: 'B', others: null, box: at(0.25, 0.1)),
      ]);
      expect([for (final r in await rows()) r.label], ['A', 'B', 'G', 'J']);

      expect(await repo.validate(kitId, profile), 4);
      final swatches = await db.select(db.paletteSwatches).get();
      // Humbrol has an 11 in the catalogue: not Revell's 11.
      expect(
        {for (final s in swatches) s.manualCode: s.manualPaintId},
        {'11': null, '302': null, '7': null, '302 + 378 (50/50)': null},
      );
    });

    test('a row without its letter waits; the letter can be typed', () async {
      await repo.saveReading(kitId, pageId, [
        (code: '99', label: '', others: null, box: at(0.1, 0.1)),
      ]);
      expect(await repo.validate(kitId, profile), 0);
      final row = (await rows()).single;
      await repo.setLabel(row, 'A');
      expect(await repo.validate(kitId, profile), 1);
      expect((await rows()).single.label, 'A');
    });

    test('a new reading finds a checked row by its letter', () async {
      await repo.saveReading(kitId, pageId, [
        (code: '99', label: 'A', others: null, box: at(0.1, 0.1)),
      ]);
      final first = (await rows()).single;
      await repo.setCode(first, '90');
      await repo.validate(kitId, profile);
      final proposed = await repo.saveReading(kitId, pageId, [
        (code: '99', label: 'A', others: null, box: at(0.1, 0.12)),
      ]);
      expect(proposed, 0);
      final row = (await rows()).single;
      expect(row.code, '90');
      expect(row.top, 0.12);
    });

    test('a colour added by hand keeps its letter', () async {
      await repo.addRow(kitId, '52', profile, label: 'F');
      final row = (await rows()).single;
      expect((row.label, row.code), ('F', '52'));
      expect(row.swatchId, isNotNull);
      // Platz: "C28" typed is printed "28".
      await repo.addRow(kitId, 'C28', ColourCodeProfile.platz);
      expect((await rows()).last.label, '28');
    });

    test('Platz: a code typed over a box not read can be validated', () async {
      const platz = ColourCodeProfile.platz;
      await repo.saveReading(kitId, pageId, [
        (code: '', label: '', others: null, box: at(0.1, 0.1)),
        (code: '', label: '', others: null, box: at(0.1, 0.2)),
      ]);
      final [first, second] = await rows();
      await repo.setCode(first, 'C3', platz);
      expect((await rows()).first.label, '3');
      // A row left in that state by the earlier version: mended.
      await repo.setCode(second, 'C10');
      expect(await repo.validate(kitId, platz), 2);
      final all = await rows();
      expect([for (final r in all) r.label], ['3', '10']);
      expect(all.every((r) => r.swatchId != null), isTrue);
    });
  });
}
