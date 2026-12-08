import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/guided_entry.dart';
import 'package:scaleshade/features/placements/part_keypad.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/placements/placement_summary.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

void main() {
  late AppDatabase db;
  late PlacementRepository repo;
  late StepRepository steps;
  late PaletteRepository palette;
  late int kitId;
  late int pageId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = PlacementRepository(db);
    steps = StepRepository(db);
    palette = PaletteRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Zero',
      manufacturer: 'Tamiya',
      reference: '61016',
      scale: '1/48',
      status: KitStatus.notStarted,
    );
    pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
            imageWidth: const Value(1000),
            imageHeight: const Value(1400),
          ),
        );
  });
  tearDown(() => db.close());

  Future<StepWithZones> stepNumber(int n) async =>
      (await steps.watchSteps(kitId).first).firstWhere(
        (s) => s.step.number == n,
      );

  Future<int> place(int stepId, int swatchId, String part, double x, double y) {
    return repo.addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      swatchId: swatchId,
      partReference: part,
      x: x,
      y: y,
    );
  }

  test('the colours of a part join one placement per step', () async {
    await steps.addStep(kitId, pageId, (
      left: 0,
      top: 0,
      width: 1,
      height: 0.5,
    ));
    final step = await stepNumber(1);
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final first = await place(step.step.id, grey, 'b12', 0.2, 0.2);
    final second = await place(step.step.id, black, 'B12', 0.3, 0.2);
    expect(second, first);
    expect(await db.select(db.parts).get(), hasLength(1));

    var parts = await repo.watchPlacedParts(kitId).first;
    expect(parts.single.colours.map((c) => c.swatchId), [grey, black]);
    // The point of the first tap is kept.
    expect(parts.single.placement.x, 0.2);
    var colours = await repo.watchPlacements(kitId).first;
    expect(colours, hasLength(2));

    // Another part with the same colour: a second placement, merged back
    // when it becomes B12 again.
    await place(step.step.id, grey, 'C3', 0.5, 0.2);
    parts = await repo.watchPlacedParts(kitId).first;
    expect(parts, hasLength(2));
    await repo.changePart(kitId, parts.last.placement, 'B12');
    parts = await repo.watchPlacedParts(kitId).first;
    expect(parts.single.colours, hasLength(2));
    expect((await db.select(db.parts).get()).map((p) => p.reference).toSet(), {
      'B12',
      'C3',
    });

    // A colour changed to one the part has already is not doubled.
    colours = await repo.watchPlacements(kitId).first;
    await repo.changeColour(colours.last, grey);
    expect((await repo.watchPlacements(kitId).first).single.swatchId, grey);

    // The placement goes with its last colour; parts stay declared.
    await repo.removeColour((await repo.watchPlacements(kitId).first).single);
    expect(await repo.watchPlacedParts(kitId).first, isEmpty);
    expect(await db.select(db.parts).get(), hasLength(2));
  });

  test('colours are painted one by one and kept when re-chosen', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final red = await palette.addSwatch(kitId: kitId, manualCode: 'XF-7');
    final id = await place(step.step.id, grey, 'A1', 0.2, 0.2);
    await place(step.step.id, black, 'A1', 0.2, 0.2);
    final greyColour = (await repo.watchPlacements(kitId).first).firstWhere(
      (c) => c.swatchId == grey,
    );
    await repo.setPainted([greyColour.id], true);

    await repo.setColours(id, {grey, red});
    final colours = await repo.watchPlacements(kitId).first;
    expect(
      {for (final c in colours) c.swatchId: c.isPainted},
      {grey: true, red: false},
    );

    // No colour: a part fitted unpainted stays placed.
    await repo.setColours(id, {});
    final parts = await repo.watchPlacedParts(kitId).first;
    expect(parts.single.colours, isEmpty);
    expect(await repo.watchPlacements(kitId).first, isEmpty);
  });

  test('a swatch or a step deleted takes its colours and marks', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    await place(step.step.id, grey, 'A1', 0.2, 0.2);
    await place(step.step.id, black, 'A1', 0.2, 0.2);
    for (final swatch in [grey, black]) {
      await repo.addColourMark(
        stepId: step.step.id,
        pageId: pageId,
        swatchId: swatch,
        left: 0.1,
        top: 0.1,
        width: 0.02,
        height: 0.02,
      );
    }

    final swatches = await palette.watchSwatches(kitId).first;
    await palette.deleteSwatch(swatches.firstWhere((s) => s.id == grey));
    expect((await repo.watchPlacements(kitId).first).single.swatchId, black);
    expect((await repo.watchColourMarks(kitId).first).single.swatchId, black);

    await steps.deleteStep(step.step);
    expect(await db.select(db.placements).get(), isEmpty);
    expect(await db.select(db.placementColours).get(), isEmpty);
    expect(await db.select(db.colourMarks).get(), isEmpty);
  });

  test('cutting or merging steps keeps placed parts and marks', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final swatch = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    await place(step.step.id, swatch, 'A1', 0.5, 0.2);
    await place(step.step.id, swatch, 'A2', 0.5, 0.8);
    await repo.addColourMark(
      stepId: step.step.id,
      pageId: pageId,
      swatchId: swatch,
      left: 0.4,
      top: 0.7,
      width: 0.02,
      height: 0.02,
    );
    await steps.setStepVerified(step.step.id, true);
    expect((await stepNumber(1)).zones.single.isVerified, isTrue);

    await steps.splitZone(step.zones.single, horizontal: true, at: 0.5);
    final first = await stepNumber(1);
    final second = await stepNumber(2);
    var placed = await repo.watchPlacements(kitId).first;
    expect(
      {for (final p in placed) p.partLabel: p.stepId},
      {'A1': first.step.id, 'A2': second.step.id},
    );
    expect(
      (await repo.watchColourMarks(kitId).first).single.stepId,
      second.step.id,
    );
    // The cut step is to be checked again.
    expect(first.zones.single.isVerified, isFalse);

    await steps.mergeSteps(first.step, second.step);
    placed = await repo.watchPlacements(kitId).first;
    expect(placed, hasLength(2));
    expect(placed.map((p) => p.stepId).toSet(), {first.step.id});
    expect(
      (await repo.watchColourMarks(kitId).first).single.stepId,
      first.step.id,
    );
  });

  test('"to paint before" lists unpainted parts by colour', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
    await place(step.step.id, olive, 'B14', 0.1, 0.1);
    await place(step.step.id, olive, 'B12', 0.2, 0.1);
    await place(step.step.id, black, 'C3', 0.3, 0.1);
    await place(step.step.id, black, 'A7', 0.4, 0.1);
    final a7 = (await repo.watchPlacements(kitId).first).firstWhere(
      (c) => c.partLabel == 'A7',
    );
    await repo.setPainted([a7.id], true);

    final swatches = {
      for (final s in await palette.watchSwatches(kitId).first) s.id: s,
    };
    final placed = await repo.watchPlacements(kitId).first;
    expect(
      toPaintBefore(placed, swatches),
      'C3 en couleur 1 (XF-1), B12 et B14 en couleur 2 (XF-62)',
    );
    expect(frenchList(['A', 'B', 'C']), 'A, B et C');
    expect(toPaintBefore(const [], swatches), isNull);
  });

  test('marks near a part are proposed, marks with no part listed', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final red = await palette.addSwatch(kitId: kitId, manualCode: 'XF-7');
    Future<void> mark(int swatch, double x, double y) => repo.addColourMark(
      stepId: step.step.id,
      pageId: pageId,
      swatchId: swatch,
      left: x - 0.01,
      top: y - 0.01,
      width: 0.02,
      height: 0.02,
    );
    await mark(grey, 0.30, 0.30);
    await mark(black, 0.33, 0.32);
    // Far away: on the other side of the page.
    await mark(red, 0.80, 0.80);
    final marks = await repo.watchColourMarks(kitId).first;

    // Page 1000 × 1400: 0.04 of the height is 0.056 of the width.
    expect(
      nearSwatches(
        stepId: step.step.id,
        pageId: pageId,
        point: (x: 0.32, y: 0.34),
        marks: marks,
        pageRatio: 1000 / 1400,
      ),
      {grey, black},
    );
    expect(
      nearSwatches(
        stepId: step.step.id + 1,
        pageId: pageId,
        point: (x: 0.32, y: 0.34),
        marks: marks,
        pageRatio: 1000 / 1400,
      ),
      isEmpty,
    );

    await place(step.step.id, grey, 'A1', 0.32, 0.34);
    await place(step.step.id, black, 'A1', 0.32, 0.34);
    final parts = await repo.watchPlacedParts(kitId).first;
    expect(marksWithoutPart(marks, parts).map((m) => m.swatchId), [red]);
  });

  test('a new mark takes the size measured in the colour table', () async {
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final other = await palette.addSwatch(kitId: kitId, manualCode: 'XF-7');
    expect(markSizeFor(grey, const []), defaultMarkSize);
    for (final (i, (swatch, w)) in [(grey, 0.03), (black, 0.05)].indexed) {
      await db
          .into(db.colourTableRows)
          .insert(
            ColourTableRowsCompanion.insert(
              kitId: kitId,
              position: i,
              code: 'XF-$i',
              pageId: Value(pageId),
              left: const Value(0.1),
              top: const Value(0.1),
              width: Value(w),
              height: const Value(0.02),
              swatchId: Value(swatch),
            ),
          );
    }
    final rows = await db.select(db.colourTableRows).get();
    expect(markSizeFor(grey, rows), (width: 0.03, height: 0.02));
    // A swatch not in the table: the usual size of the table's markers.
    expect(markSizeFor(other, rows).height, 0.02);
  });

  test('the number pad', () {
    var digits = '';
    for (final key in ['0', '2', '8']) {
      digits = PartKeypad.applyKey(digits, key);
    }
    expect(digits, '28');
    expect(PartKeypad.applyKey(digits, '<'), '2');
    expect(PartKeypad.applyKey(digits, 'C'), '');
    expect(PartKeypad.applyKey('1234', '5'), '1234');
  });

  test(
    'a part printed twice in a step: one placement, two references',
    () async {
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: 0,
        width: 1,
        height: 1,
      ));
      final stepId = (await stepNumber(1)).step.id;
      final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
      final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
      final a7 = await place(stepId, grey, 'A7', 0.2, 0.2);
      await repo.addColour(a7, black);
      // No page image: the reference is kept, without a box.
      final store = PhotoStore(Directory.systemTemp.createTempSync('labels'));
      final (left, box) = await repo.addLabel(a7, 0.7, 0.2, store);
      expect(box, isNull);
      await repo.addLabel(a7, 0.7, 0.6, store);

      var placed = (await repo.watchPlacedParts(kitId).first).single;
      expect(placed.colours.map((c) => c.swatchId), [grey, black]);
      expect(placed.labels.map((l) => (l.x, l.y)), [(0.7, 0.2), (0.7, 0.6)]);

      await repo.deleteLabel(left);
      final removed =
          (await repo.watchPlacedParts(kitId).first).single.labels.single;
      expect(removed.y, 0.6);

      // A7 was in fact A8, already placed: its references join A8's.
      final a8 = await place(stepId, grey, 'A8', 0.5, 0.5);
      await repo.changePart(kitId, placed.placement, 'A8');
      placed = (await repo.watchPlacedParts(kitId).first).single;
      expect(placed.placement.id, a8);
      expect(placed.labels.map((l) => (l.x, l.y)), [(0.7, 0.6), (0.2, 0.2)]);

      await repo.deletePlacement(a8);
      expect(await db.select(db.placementLabels).get(), isEmpty);
    },
  );
}
