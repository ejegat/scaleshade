import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/reading/marker_reader.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';
import 'package:scaleshade/features/reading/part_code_reading.dart';
import 'package:scaleshade/features/reading/part_codes.dart';

final black = img.ColorRgb8(0, 0, 0);
final white = img.ColorRgb8(255, 255, 255);

/// A black code box of 24 px with a white digit-like bar inside, at
/// ([x], [y]).
void codeBox(img.Image page, int x, int y, {int width = 24}) {
  img.fillRect(page, x1: x, y1: y, x2: x + width - 1, y2: y + 23, color: black);
  img.fillRect(
    page,
    x1: x + 8,
    y1: y + 5,
    x2: x + 12,
    y2: y + 18,
    color: white,
  );
}

const rules = PartCodeRules(
  boxHeight: 0.01,
  codes: {'C8', 'C33'},
  sprues: {'C': 40},
  codeOf: _code,
);

String _code(int n) => 'C$n';

void main() {
  test('code boxes are found even with a broken outline', () {
    final page = img.Image(width: 1700, height: 2400)..clear(white);
    codeBox(page, 300, 400);
    // Digits touching the sides: only the top and bottom edges are whole.
    img.fillRect(page, x1: 600, y1: 400, x2: 627, y2: 427, color: black);
    img.fillRect(
      page,
      x1: 600,
      y1: 404,
      x2: 606,
      y2: 423,
      color: white,
    ); // left side open
    img.fillRect(page, x1: 612, y1: 404, x2: 623, y2: 423, color: white);
    // A large step box: not a code box, nor any part of it.
    img.fillRect(page, x1: 900, y1: 400, x2: 939, y2: 439, color: black);
    img.fillRect(page, x1: 915, y1: 408, x2: 922, y2: 430, color: white);
    final boxes = findCodeBoxes(PageBitmap.fromImage(page), 0.01);
    expect({for (final b in boxes) (b.left, b.top)}, {(300, 400), (600, 400)});
  });

  test('a box takes the part written above it; a lone box has none', () {
    final scan = PartCodeScan(
      width: 1700,
      height: 2400,
      boxes: [Blob(300, 440, 323, 463, 400), Blob(800, 800, 823, 823, 400)],
      sheet: null,
      cells: [
        const Rect.fromLTWH(0, 0, 260, 160),
        const Rect.fromLTWH(260, 0, 260, 160),
      ],
      shapes: const [null, null],
      labels: [(reference: 'C10', box: const Rect.fromLTWH(290, 400, 60, 34))],
      stuck: const [],
    );
    ReadWord word(String text, double left) =>
        (text: text, box: Rect.fromLTWH(left, 40, 40, 60));
    final marks = codeMarks(scan, [word('8', 100), word('8', 360)], rules);
    expect(
      [for (final m in marks) (m.code, m.part)],
      [('C8', 'C10'), ('C8', null)],
    );
  });

  test('a code not in the table is left out', () {
    final scan = PartCodeScan(
      width: 1700,
      height: 2400,
      boxes: [Blob(300, 440, 323, 463, 400)],
      sheet: null,
      cells: [const Rect.fromLTWH(0, 0, 260, 160)],
      shapes: const [null],
      labels: const [],
      stuck: const [],
    );
    final marks = codeMarks(scan, [
      (text: '29', box: const Rect.fromLTWH(100, 40, 40, 60)),
    ], rules);
    expect(marks, isEmpty);
  });

  test('a code stuck to its part is split; a step reference is ignored', () {
    final page = img.Image(width: 1700, height: 2400)..clear(white);
    // "C8" in bold, then the box of 33 touching it.
    img.fillRect(page, x1: 200, y1: 600, x2: 215, y2: 627, color: black);
    img.fillRect(page, x1: 220, y1: 600, x2: 235, y2: 627, color: black);
    codeBox(page, 238, 602);
    // "assembled in ■8": a box in a sentence.
    codeBox(page, 700, 1000);
    final words = <ReadWord>[
      (text: 'C833', box: const Rect.fromLTWH(198, 598, 66, 32)),
      (text: 'in', box: const Rect.fromLTWH(670, 1000, 24, 24)),
    ];
    final scan = scanPartCodes(img.encodePng(page), words, [
      (left: 0.0, top: 0.0, width: 1.0, height: 1.0),
    ], rules);
    expect(scan.boxes, isEmpty);
    expect(scan.stuck.single.part, 'C8');
    expect(scan.stuck.single.code, 'C33');
  });

  test('the codes are kept with the step numbers read on the page', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'BMW',
            manufacturer: 'NuNu',
            reference: '1',
            scale: '1/24',
          ),
        );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p.jpg',
            imageWidth: const Value(1700),
            imageHeight: const Value(2400),
          ),
        );
    await savePageReading(db, pageId, {'stepMarks': <Object>[]});
    await savePageReading(db, pageId, {
      'codeMarks': [
        const CodeMark(
          code: 'C8',
          part: 'C10',
          box: (left: 0.1, top: 0.2, width: 0.01, height: 0.01),
        ).toJson(),
      ],
    });
    final json = jsonDecode(
      (await db.select(db.pageReadings).getSingle()).resultJson,
    ) as Map<String, dynamic>;
    expect(json.keys, containsAll(['stepMarks', 'codeMarks']));
    final marks = await watchCodeMarks(db, kitId).first;
    expect(marks[pageId]!.single.part, 'C10');
  });
}
