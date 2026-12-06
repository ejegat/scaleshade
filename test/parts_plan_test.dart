import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/placements/plan_parts.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';
import 'package:scaleshade/features/reading/parts_plan.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

PlanNumber _n(int number, double x, double y, {bool unused = false}) =>
    PlanNumber(
      number: number,
      box: (left: x, top: y, width: 0.01, height: 0.008),
      unused: unused,
    );

void main() {
  group('reading the plan', () {
    test('numbers alone are kept; titles, codes and sentences are not', () {
      Rect at(double x, double y, [double w = 24]) =>
          Rect.fromLTWH(x, y, w, 20);
      final numbers = planNumbers(
        [
          (text: '26', box: at(100, 100)),
          (text: '58.', box: at(300, 100)),
          (text: '07242', box: at(1500, 40, 60)),
          (text: 'PAGE', box: at(1400, 2300, 60)),
          (text: '5', box: at(1470, 2300, 12)),
          (text: '4X', box: at(700, 1000)),
          // Read again on an enlarged quarter of the page.
          (text: '26', box: at(101, 101)),
          // Too big for a part number.
          (text: '1', box: Rect.fromLTWH(800, 800, 40, 90)),
        ],
        width: 1696,
        height: 2400,
      );
      expect([for (final n in numbers) n.number], [26, 58]);
    });

    test('words read on an enlarged quarter go back to the page', () {
      final words = wordsOnPage(
        (png: Uint8List(0), left: 800, top: 1000, scale: 2),
        [(text: '92', box: const Rect.fromLTWH(100, 40, 40, 30))],
      );
      expect(words.single.box, const Rect.fromLTWH(850, 1020, 20, 15));
    });

    test('a number on the grey stippled background is unused', () {
      final image = img.Image(width: 600, height: 300)
        ..clear(img.ColorRgb8(255, 255, 255));
      final black = img.ColorRgb8(0, 0, 0);
      // Grey stipple on the left half: a dot every 3 pixels.
      for (var y = 0; y < 300; y += 3) {
        for (var x = 0; x < 300; x += 3) {
          image.setPixel(x, y, black);
        }
      }
      // Two "numbers": a solid block on grey, one on white.
      img.fillRect(image, x1: 140, y1: 140, x2: 164, y2: 160, color: black);
      img.fillRect(image, x1: 440, y1: 140, x2: 464, y2: 160, color: black);
      // A drawing line next to the white one.
      img.drawLine(image, x1: 400, y1: 120, x2: 520, y2: 180, color: black);
      final page = PageBitmap.fromImage(image);
      expect(
        onGreyBackground(page, const Rect.fromLTRB(140, 140, 165, 161)),
        isTrue,
      );
      expect(
        onGreyBackground(page, const Rect.fromLTRB(440, 140, 465, 161)),
        isFalse,
      );
    });
  });

  group('parts of the plan', () {
    Sprue sprue(int id, String name, double l, double t, double w, double h) =>
        Sprue(
          id: id,
          kitId: 1,
          name: name,
          partCount: 10,
          copies: 1,
          pageId: 5,
          left: l,
          top: t,
          width: w,
          height: h,
        );

    test('a number joins the sprue whose zone holds it', () {
      final parts = planParts(
        [
          _n(26, 0.2, 0.2),
          _n(12, 0.7, 0.2),
          _n(3, 0.5, 0.9),
          // In the small zone drawn inside the big one.
          _n(40, 0.32, 0.32),
          // Read twice, once on grey: still used.
          _n(58, 0.1, 0.1),
          _n(58, 0.15, 0.1, unused: true),
          _n(85, 0.3, 0.1, unused: true),
        ],
        [
          sprue(1, 'Carrosserie', 0, 0, 0.5, 0.5),
          sprue(2, 'B', 0.6, 0, 0.3, 0.3),
          sprue(3, 'Roues', 0.3, 0.3, 0.1, 0.1),
        ],
        5,
      );
      final byRef = {for (final p in parts) p.reference: p};
      expect(byRef.keys, containsAll(['26', 'B12', '3', '40', '58', '85']));
      expect(byRef['26']!.sprue, 'Carrosserie');
      expect(byRef['B12']!.sprue, 'B');
      expect(byRef['3']!.sprue, isNull);
      expect(byRef['40']!.sprue, 'Roues');
      expect(byRef['58']!.unused, isFalse);
      expect(byRef['85']!.unused, isTrue);
    });

    late AppDatabase db;
    late PlanPartsRepository plan;
    late PlacementRepository placements;
    late int kitId;
    late int pageId;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      plan = PlanPartsRepository(db);
      placements = PlacementRepository(db);
      kitId = await KitRepository(db).addKit(
        name: 'Shelby',
        manufacturer: 'Revell',
        reference: '07242',
        scale: '1/24',
        status: KitStatus.preparing,
      );
      pageId = await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: 5,
              imagePath: 'p5.jpg',
              imageWidth: const Value(1696),
              imageHeight: const Value(2400),
            ),
          );
      await placements.setSpruePlanPage(kitId, pageId);
    });
    tearDown(() => db.close());

    Future<Map<String, Part>> parts() async => {
      for (final p in await db.select(db.parts).get()) p.reference: p,
    };

    test('validated, the plan gives parts that follow the zones', () async {
      final sprue = await placements.addSprue(
        kitId,
        'Carrosserie',
        30,
        pageId: pageId,
        zone: (left: 0, top: 0, width: 0.5, height: 0.5),
      );
      await plan.saveReading(pageId, [
        _n(26, 0.2, 0.2),
        _n(55, 0.3, 0.3, unused: true),
        _n(3, 0.7, 0.7),
      ]);
      var reading = await plan.watchReading(kitId).first;
      expect(reading!.validated, isFalse);
      expect(await parts(), isEmpty);

      await plan.apply(kitId);
      reading = await plan.watchReading(kitId).first;
      expect(reading!.validated, isTrue);
      var all = await parts();
      expect(all.keys, unorderedEquals(['26', '55', '3']));
      expect(all['26']!.sprue, 'Carrosserie');
      expect(all['55']!.isUnused, isTrue);
      expect(all['3']!.sprue, isNull);
      expect(all.values.every((p) => p.fromPlan), isTrue);

      // The zone grows over part 3: it joins the sprue.
      await placements.setSprueZone(sprue, pageId, (
        left: 0,
        top: 0,
        width: 0.9,
        height: 0.9,
      ));
      await plan.refresh(kitId);
      expect((await parts())['3']!.sprue, 'Carrosserie');

      // Eric says 55 is used after all.
      await plan.setUnused(kitId, reading, 1, false);
      all = await parts();
      expect(all['55']!.isUnused, isFalse);
    });

    test('a plan part stays without colour; a part read no more goes, '
        'unless it has a colour', () async {
      final steps = StepRepository(db);
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: 0,
        width: 1,
        height: 1,
      ));
      final stepId = (await db.select(db.buildSteps).getSingle()).id;
      final red = await PaletteRepository(db)
          .addSwatch(kitId: kitId, manualCode: '31');
      await plan.saveReading(pageId, [_n(26, 0.2, 0.2), _n(27, 0.3, 0.2)]);
      await plan.apply(kitId);

      // A colour placed on 26, then removed: 26 stays (it is on the plan).
      final id = await placements.addPlacement(
        kitId: kitId,
        stepId: stepId,
        pageId: pageId,
        swatchId: red,
        partReference: '26',
        x: 0.5,
        y: 0.5,
      );
      final placed = (await placements.watchPlacements(kitId).first).single;
      expect(placed.placement.id, id);
      await placements.deletePlacement(placed);
      expect((await parts()).keys, unorderedEquals(['26', '27']));

      // Read again without 26 nor 27; 27 has a colour now.
      await placements.addPlacement(
        kitId: kitId,
        stepId: stepId,
        pageId: pageId,
        swatchId: red,
        partReference: '27',
        x: 0.5,
        y: 0.5,
      );
      await plan.saveReading(pageId, [_n(30, 0.2, 0.2)]);
      await plan.apply(kitId);
      final all = await parts();
      expect(all.keys, unorderedEquals(['27', '30']));
      expect(all['27']!.fromPlan, isFalse);
    });
  });
}
