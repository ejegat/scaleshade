import 'dart:ui' show Rect;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/reading/marker_reader.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';
import 'package:scaleshade/features/reading/step_detection.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

/// A white page with a step box (black, white "7" inside), a small colour
/// box and a frame.
img.Image syntheticPage() {
  final page = img.Image(width: 1000, height: 1400)
    ..clear(img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);
  final white = img.ColorRgb8(255, 255, 255);
  img.fillRect(page, x1: 60, y1: 80, x2: 95, y2: 115, color: black);
  img.drawString(page, '7', font: img.arial24, x: 71, y: 85, color: white);
  // A colour code box, too small for a step number.
  img.fillRect(page, x1: 400, y1: 400, x2: 412, y2: 412, color: black);
  img.fillRect(page, x1: 403, y1: 403, x2: 406, y2: 409, color: white);
  // A frame around the step.
  img.drawRect(
    page,
    x1: 40,
    y1: 60,
    x2: 900,
    y2: 700,
    color: black,
    thickness: 3,
  );
  return page;
}

FracRect box(double left, double top) =>
    (left: left, top: top, width: 0.03, height: 0.02);

void main() {
  group('page analysis', () {
    test('Otsu separates ink from paper', () {
      final page = PageBitmap.fromImage(syntheticPage());
      expect(page.threshold, inInclusiveRange(1, 255));
      expect(page.isInk(70, 90), isTrue);
      expect(page.isInk(500, 1000), isFalse);
    });

    test('a filled step box and a frame are found, not the small box', () {
      final page = PageBitmap.fromImage(syntheticPage());
      final blobs = findBlobs(page);
      final boxes = findFilledBoxes(
        page,
        blobs,
        minHeight: StepMarkerProfile.platz.minHeight,
        maxHeight: StepMarkerProfile.platz.maxHeight,
      );
      expect(boxes.single.left, 60);
      expect(boxes.single.top, 80);
      final frames = findFrames(page, blobs);
      expect(frames.single.left, 40);
    });

    test('the contact sheet has one cell per candidate box', () {
      final scan = scanPage(
        img.encodePng(syntheticPage()),
        StepMarkerProfile.platz,
      );
      expect(scan.boxes, hasLength(1));
      expect(scan.cells, hasLength(1));
      expect(scan.sheet, isNotNull);
      final sheet = img.decodePng(scan.sheet!)!;
      // Corners of the cell are white; the digit, now black, is inside.
      expect(sheet.getPixel(2, 2).r, 255);
      var dark = 0;
      for (final p in sheet) {
        if (p.r < 128) dark++;
      }
      expect(dark, greaterThan(50));
    });
  });

  group('reading the numbers', () {
    test('step numbers are parsed with usual confusions fixed', () {
      expect(parseStepNumber('7'), 7);
      expect(parseStepNumber('13'), 13);
      expect(parseStepNumber('1O'), 10);
      expect(parseStepNumber('l4'), 14);
      expect(parseStepNumber('0'), isNull);
      expect(parseStepNumber('123'), isNull);
      expect(parseStepNumber('Body'), isNull);
    });

    test('words are matched to the cells they fall in', () {
      final scan = scanPage(
        img.encodePng(syntheticPage()),
        StepMarkerProfile.platz,
      );
      final cell = scan.cells.single;
      final marks = marksOf(scan, [
        (
          text: '7',
          box: Rect.fromCenter(center: cell.center, width: 20, height: 40),
        ),
        (text: 'X', box: const Rect.fromLTWH(5000, 5000, 10, 10)),
      ], 3);
      expect(marks.single.number, 7);
      expect(marks.single.pageIndex, 3);
      expect(marks.single.box.left, closeTo(0.06, 0.001));
    });
  });

  group('step plan', () {
    test('zones run from one number to the next, across pages', () {
      final plan = planSteps([
        PageMarks(
          pageIndex: 0,
          marks: [
            StepMark(pageIndex: 0, number: 1, box: box(0.05, 0.05)),
            StepMark(pageIndex: 0, number: 2, box: box(0.05, 0.5)),
          ],
          frames: const [],
        ),
        PageMarks(
          pageIndex: 1,
          marks: [
            StepMark(pageIndex: 1, number: 3, box: box(0.05, 0.4)),
            // A stray number, read out of order.
            StepMark(pageIndex: 1, number: 1, box: box(0.5, 0.8)),
            StepMark(pageIndex: 1, number: 5, box: box(0.05, 0.9)),
          ],
          frames: const [],
        ),
      ]);
      expect(plan.steps.map((s) => s.number), [1, 2, 3, 5]);
      expect(plan.missing, [4]);
      expect(plan.ignored.single.number, 1);
      final one = plan.steps[0].zones[0]!;
      expect(one.top, closeTo(0.04, 0.001));
      expect(one.top + one.height, closeTo(0.49, 0.001));
      // Step 2 goes on above step 3 on the next page.
      expect(plan.steps[1].zones.keys, [0, 1]);
      expect(plan.steps[1].zones[1]!.top, closeTo(0.02, 0.001));
      expect(
        plan.steps[3].zones[1]!.top + plan.steps[3].zones[1]!.height,
        closeTo(0.98, 0.001),
      );
    });

    test('a frame around one step only becomes its zone', () {
      const frame = (left: 0.03, top: 0.03, width: 0.9, height: 0.4);
      const page = (left: 0.01, top: 0.01, width: 0.98, height: 0.98);
      final plan = planSteps([
        PageMarks(
          pageIndex: 0,
          marks: [
            StepMark(pageIndex: 0, number: 1, box: box(0.05, 0.05)),
            StepMark(pageIndex: 0, number: 2, box: box(0.05, 0.6)),
          ],
          frames: const [frame, page],
        ),
      ]);
      expect(plan.steps[0].zones[0], frame);
      // Step 2 has no frame of its own: a band down to the page frame.
      final two = plan.steps[1].zones[0]!;
      expect(two.left, 0.01);
      expect(two.top + two.height, closeTo(0.99, 0.001));
    });
  });

  group('proposed steps in the database', () {
    late AppDatabase db;
    late StepRepository steps;
    late int kitId;
    late int pageId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      steps = StepRepository(db);
      kitId = await KitRepository(db).addKit(
        name: 'Audi',
        manufacturer: 'NuNu',
        reference: 'PN24004',
        scale: '1/24',
        status: KitStatus.notStarted,
      );
      pageId = await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: 1,
              imagePath: 'p1.jpg',
            ),
          );
    });
    tearDown(() => db.close());

    ZoneRect band(double top) =>
        (left: 0.02, top: top, width: 0.96, height: 0.3);

    test(
      'proposals are created, accepted, and kept from a new reading',
      () async {
        expect(await steps.hasOwnSteps(kitId), isFalse);
        await steps.replaceWithProposedSteps(kitId, [
          {pageId: band(0.05)},
          {pageId: band(0.5)},
        ]);
        var list = await steps.watchSteps(kitId).first;
        expect(list.map((s) => s.step.number), [1, 2]);
        expect(list.every((s) => s.zones.single.isProposed), isTrue);
        // Still only proposals: a new reading may replace them.
        expect(await steps.hasOwnSteps(kitId), isFalse);
        await steps.replaceWithProposedSteps(kitId, [
          {pageId: band(0.1)},
        ]);
        list = await steps.watchSteps(kitId).first;
        expect(list.single.zones.single.top, 0.1);

        // Moving a zone makes it Eric's: the reading no longer replaces.
        await steps.updateZone(list.single.zones.single.id, band(0.2));
        expect(await steps.hasOwnSteps(kitId), isTrue);
        expect(
          () => steps.replaceWithProposedSteps(kitId, const []),
          throwsStateError,
        );
      },
    );

    test('accepting all proposals', () async {
      await steps.replaceWithProposedSteps(kitId, [
        {pageId: band(0.05)},
        {pageId: band(0.5)},
      ]);
      await steps.acceptProposed(kitId);
      final list = await steps.watchSteps(kitId).first;
      expect(list.every((s) => !s.zones.single.isProposed), isTrue);
    });
  });
}
