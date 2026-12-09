import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/shopping/purchase_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';
import 'package:scaleshade/features/workbench/painted_parts.dart';

void main() {
  late AppDatabase db;
  late PlacementRepository placements;
  late StepRepository steps;
  late PaletteRepository palette;
  late int kitId;
  late int pageId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    placements = PlacementRepository(db);
    steps = StepRepository(db);
    palette = PaletteRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Panzer IV',
      manufacturer: 'Tamiya',
      reference: '35378',
      scale: '1/35',
      status: KitStatus.inProgress,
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
    // Three steps, one third of the page each.
    for (var i = 0; i < 3; i++) {
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: i / 3,
        width: 1,
        height: 1 / 3,
      ));
    }
  });
  tearDown(() => db.close());

  Future<KitProgress> progress() async => KitProgress(
    steps: await steps.watchSteps(kitId).first,
    placements: await placements.watchPlacements(kitId).first,
    swatches: await palette.watchSwatches(kitId).first,
    marks: await placements.watchColourMarks(kitId).first,
    parts: await placements.watchPlacedParts(kitId).first,
  );

  Future<int> stepId(int number) async => (await steps.watchSteps(kitId).first)
      .firstWhere((s) => s.step.number == number)
      .step
      .id;

  Future<int> place(
    int step,
    int swatch,
    String part, {
    String? sprue,
    bool painted = false,
  }) async {
    final id = await placements.addPlacement(
      kitId: kitId,
      stepId: await stepId(step),
      pageId: pageId,
      swatchId: swatch,
      partReference: part,
      sprue: sprue,
      x: 0.5,
      y: 0.5,
    );
    if (painted) {
      final colour = (await placements.watchPlacements(kitId).first).firstWhere(
        (c) => c.placement.id == id && c.swatchId == swatch,
      );
      await placements.setPainted([colour.id], true);
    }
    return id;
  }

  test(
    'current step, blocking colours and colours to paint meanwhile',
    () async {
      final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
      final olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
      await place(1, olive, 'A1', painted: true);
      await place(2, olive, 'C9');
      await place(2, olive, 'C8');
      await place(2, black, 'C8');
      await place(3, olive, 'D4');
      await place(3, black, 'D5', painted: true);
      await steps.setDone(await stepId(1), true);

      final p = await progress();
      expect(p.doneCount, 1);
      expect(p.current!.step.number, 2);
      expect(p.paintedCount, 2);
      expect(p.placedCount, 6);
      expect(p.partsPaintedAhead, 1);
      expect(p.perSwatch.map((c) => (c.swatch.number, c.painted, c.total)), [
        (1, 1, 2),
        (2, 1, 4),
      ]);

      final blocking = p.blocking;
      expect(blocking.map((g) => g.swatch.manualCode), ['XF-1', 'XF-62']);
      expect(blocking.last.parts, ['C8', 'C9']);
      final meanwhile = p.meanwhile;
      expect(meanwhile.single.swatch.manualCode, 'XF-62');
      expect(meanwhile.single.parts, ['D4']);
      expect(p.stepsText(meanwhile.single), 'l’étape 3');

      final c8Black = p
          .placementsOf(await stepId(2))
          .firstWhere((x) => x.partLabel == 'C8' && x.swatchId == black);
      final c8Olive = p
          .placementsOf(await stepId(2))
          .firstWhere((x) => x.partLabel == 'C8' && x.swatchId == olive);
      expect(p.colourRank(c8Black), isNull);
      expect(p.colourRank(c8Olive), '2e couleur');
    },
  );

  test('nothing blocking: colours of the next steps to get ahead', () async {
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    await place(1, black, 'A1', painted: true);
    await place(2, black, 'B2');
    await place(3, black, 'C3', painted: true);
    final p = await progress();
    expect(p.current!.step.number, 1);
    expect(p.blocking, isEmpty);
    expect(p.upcoming().single.parts, ['B2']);
    expect(p.upcoming(count: 0), isEmpty);
  });

  test('first step of a colour, the step in progress and the next', () async {
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
    final red = await palette.addSwatch(kitId: kitId, manualCode: 'XF-7');
    await place(3, black, 'C3');
    await place(2, black, 'B2');
    await place(3, olive, 'D4');
    var p = await progress();
    expect(p.firstStepOf(black), 2);
    expect(p.firstStepOf(olive), 3);
    expect(p.firstStepOf(red), isNull);
    expect([for (final s in p.currentAndNext) s.step.number], [1, 2]);
    expect(p.swatchesOn(await stepId(3)), {black, olive});

    await steps.setDone(await stepId(1), true);
    await steps.setDone(await stepId(2), true);
    p = await progress();
    expect([for (final s in p.currentAndNext) s.step.number], [3]);
    await steps.setDone(await stepId(3), true);
    expect((await progress()).currentAndNext, isEmpty);
  });

  test('free articles can be removed and put back', () async {
    final purchases = PurchaseRepository(db);
    final xf1 = await (db.select(
      db.paints,
    )..where((p) => p.code.equals('XF-1'))).getSingle();
    expect(await purchases.addFree(paintId: xf1.id), isNotNull);
    expect(await purchases.addFree(paintId: xf1.id), isNull);
    final mark = (await purchases.watchMarks().first).single;
    expect((mark.paintId, mark.addedByHand), (xf1.id, true));
    await purchases.remove(mark.id);
    expect(await purchases.watchMarks().first, isEmpty);
    await purchases.restore(mark);
    expect((await purchases.watchMarks().first).single.id, mark.id);
  });

  test('painted parts by sprue, by colour and filtered', () async {
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
    final partsRepo = PartsRepository(db);
    await partsRepo.addSprue(kitId, 'A', 4);
    await place(1, black, 'A1', painted: true);
    await place(2, black, 'A2'); // current step: blocking
    await place(3, black, 'A3', painted: true);
    await place(3, olive, 'A3'); // partial
    await place(3, olive, 'B7'); // sprue B added with it, later
    await place(3, olive, '12'); // no sprue letter
    await partsRepo.addSprue(kitId, 'Roues', 6);
    await place(3, olive, '26', sprue: 'Roues'); // a named sprue
    await steps.setDone(await stepId(1), true);

    final p = await progress();
    final everything = await placements.watchPlacements(kitId).first;
    final sprues = await partsRepo.watchSprues(kitId).first;
    final declared = await partsRepo.watchParts(kitId).first;
    PaintedParts parts({int? swatchId}) => PaintedParts(
      progress: p,
      placements: everything,
      sprues: sprues,
      declared: declared,
      swatches: [for (final c in p.perSwatch) c.swatch],
      swatchId: swatchId,
    );

    final all = parts();
    final groups = all.bySprue;
    expect(groups.map((g) => g.title), [
      'Grappe A',
      'Grappe B',
      'Roues',
      'Autres pièces',
    ]);
    // A named sprue lists its declared parts and the one placed on it.
    expect(groups[2].parts.map((x) => x.reference).last, 'Roues 26');
    expect(groups[2].parts, hasLength(7));
    final a = groups.first;
    expect(a.parts.map((x) => (x.reference, x.state)), [
      ('A1', PartState.painted),
      ('A2', PartState.blocking),
      ('A3', PartState.partial),
      ('A4', PartState.none),
    ]);
    expect((a.painted, a.toPaint), (1, 3));
    expect(groups[1].parts.single.state, PartState.later);

    final byColour = all.byColour;
    expect(byColour.map((c) => (c.swatch.manualCode, c.painted)), [
      ('XF-1', 2),
      ('XF-62', 0),
    ]);
    expect(all.stepsOf(all.parts.firstWhere((x) => x.reference == 'A3')), [3]);

    // Filtered on olive: only its parts, A3 is now "later" for that colour.
    final olives = parts(swatchId: olive);
    expect(olives.bySprue.first.parts.map((x) => (x.reference, x.state)), [
      ('A3', PartState.later),
    ]);
    expect(olives.byColour.single.swatch.id, olive);
  });

  test('all steps done: no current step, nothing blocking', () async {
    for (var n = 1; n <= 3; n++) {
      await steps.setDone(await stepId(n), true);
    }
    final p = await progress();
    expect(p.current, isNull);
    expect(p.blocking, isEmpty);
    expect(p.partsPaintedAhead, 0);
  });

  test('a paint is needed while an active kit has it unpainted', () async {
    final stock = StockRepository(db);
    final xf62 = await (db.select(
      db.paints,
    )..where((p) => p.code.equals('XF-62'))).getSingle();
    // Not in the palette: not needed.
    expect(await stock.isNeededByActiveKit(xf62.id), isFalse);

    final swatch = await palette.addSwatch(
      kitId: kitId,
      manualCode: 'XF-62',
      manualPaintId: xf62.id,
    );
    // In the palette but not placed yet: needed.
    expect(await stock.isNeededByActiveKit(xf62.id), isTrue);

    final id = await place(1, swatch, 'A1');
    expect(await stock.isNeededByActiveKit(xf62.id), isTrue);
    await placements.setPainted([id], true);
    expect(await stock.isNeededByActiveKit(xf62.id), isFalse);

    // A kit not started does not count.
    await placements.setPainted([id], false);
    await (db.update(db.kits)..where((k) => k.id.equals(kitId))).write(
      const KitsCompanion(status: Value(KitStatus.notStarted)),
    );
    expect(await stock.isNeededByActiveKit(xf62.id), isFalse);
  });

  test('colour marks count in the colours of a step', () async {
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
    await place(3, olive, 'D4');
    await placements.addColourMark(
      stepId: await stepId(2),
      pageId: pageId,
      swatchId: black,
      left: 0.1,
      top: 0.4,
      width: 0.02,
      height: 0.02,
    );

    final p = await progress();
    expect(p.swatchesOn(await stepId(2)), {black});
    expect(p.firstStepOf(black), 2);
    expect(p.firstStepOf(olive), 3);
    // A mark has nothing to tick: only placed colours are counted.
    expect(p.placedCount, 1);
  });

  group('painted before or after assembly (ergonomics lot 6)', () {
    late int black;
    late int olive;
    late int s1;
    late int s2;
    late int s3;

    setUp(() async {
      black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
      olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
      s1 = await stepId(1);
      s2 = await stepId(2);
      s3 = await stepId(3);
    });

    test('the step reads in three moments', () async {
      // Step 1: A1 painted on the sprue; A2 olive after step 1, black
      // after step 3 (carried); A3 fitted unpainted.
      await place(1, olive, 'A1');
      final a2 = await place(1, olive, 'A2');
      await placements.setColours(
        a2,
        {olive, black},
        paintAfter: {olive: s1, black: s3},
      );
      await placements.placePart(
        stepId: s1,
        pageId: pageId,
        partId: await PartsRepository(db).ensurePart(kitId, 'A3'),
        x: 0.2,
        y: 0.2,
      );
      // Step 2: B1 on the sprue, a sub-assembly mark painted after step 2.
      await place(2, black, 'B1');
      final mark = await placements.addColourMark(
        stepId: s2,
        pageId: pageId,
        swatchId: olive,
        left: 0.1,
        top: 0.4,
        width: 0.02,
        height: 0.02,
      );
      await placements.setMarkPaintAfter(mark, s2);

      var p = await progress();
      expect([for (final c in p.beforeOf(s1)) c.partLabel], ['A1']);
      expect([for (final c in p.afterOf(s1)) c.partLabel], ['A2']);
      expect(
        [for (final c in p.afterOf(s3)) (c.partLabel, c.swatchId)],
        [('A2', black)],
      );
      expect([for (final x in p.partsOf(s1)) x.partLabel], ['A1', 'A2', 'A3']);
      expect(
        [
          for (final x in p.partsOf(s1))
            if (p.fittedBare(x)) x.partLabel,
        ],
        ['A2', 'A3'],
      );
      expect(p.marksAfterOf(s2).single.id, mark);
      expect(p.marksAfterOf(s1), isEmpty);

      // Arriving on step 1: only A1 must be painted first.
      expect([for (final c in p.dueOnArrival(s1)) c.partLabel], ['A1']);
      expect(p.blocking.single.parts, ['A1']);
      // The olive after step 1 does not wait while the pot is open.
      expect(p.meanwhile, isEmpty);

      // Step 1 done, A2's olive not ticked: due on arriving at step 2.
      await steps.setDone(s1, true);
      p = await progress();
      expect(
        [for (final c in p.dueOnArrival(s2)) (c.partLabel, c.swatchId)],
        [('A2', olive), ('B1', black)],
      );
      expect(p.stepsText(p.blocking.first), 'l’étape 2');
      // Painted parts screen: A2 blocks (its olive is due), A1 is partial
      // or painted only when ticked.
      final parts = PaintedParts(
        progress: p,
        placements: await placements.watchPlacements(kitId).first,
        sprues: const [],
        swatches: await palette.watchSwatches(kitId).first,
      );
      final a2State = parts.parts.firstWhere((x) => x.reference == 'A2');
      expect(a2State.state, PartState.blocking);
    });

    test('a step all after assembly, and back', () async {
      await place(2, olive, 'B1');
      final b2 = await place(2, olive, 'B2');
      await placements.setColours(b2, {olive}, paintAfter: {olive: s3});
      await placements.addColourMark(
        stepId: s2,
        pageId: pageId,
        swatchId: black,
        left: 0.1,
        top: 0.4,
        width: 0.02,
        height: 0.02,
      );

      final before = await placements.setStepPaintAfter(s2, true);
      var p = await progress();
      expect([for (final c in p.afterOf(s2)) c.partLabel], ['B1']);
      // Carried further: kept.
      expect([for (final c in p.afterOf(s3)) c.partLabel], ['B2']);
      expect(p.marksAfterOf(s2), hasLength(1));

      await placements.setStepPaintAfter(s2, false);
      p = await progress();
      expect(p.beforeOf(s2), hasLength(2));
      expect(p.marksAfterOf(s2), isEmpty);

      await placements.restorePaintAfter(before);
      p = await progress();
      expect(p.beforeOf(s2).single.partLabel, 'B1');
      expect(p.afterOf(s3).single.partLabel, 'B2');
    });

    test('a step gone or reordered reads as the placement\'s step', () async {
      final a1 = await place(1, olive, 'A1');
      await placements.setColours(a1, {olive}, paintAfter: {olive: s3});
      final mark = await placements.addColourMark(
        stepId: s1,
        pageId: pageId,
        swatchId: black,
        left: 0.1,
        top: 0.1,
        width: 0.02,
        height: 0.02,
      );
      await placements.setMarkPaintAfter(mark, s3);

      // Step 3 moved before step 1: painted after step 1, nothing rewritten.
      await steps.setNumber((await steps.watchSteps(kitId).first).last.step, 1);
      var p = await progress();
      expect(p.afterOf(s1).single.partLabel, 'A1');
      expect(p.afterOf(s1).single.paintAfterStepId, s3);

      // Step 3 deleted: back on the placement's step, still after.
      final step3 = (await steps.watchSteps(kitId).first)
          .firstWhere((s) => s.step.id == s3)
          .step;
      await steps.deleteStep(step3);
      p = await progress();
      expect(p.afterOf(s1).single.paintAfterStepId, s1);
      expect(p.marksAfterOf(s1).single.paintAfterStepId, s1);
    });

    test(
      'merging the target step carries the colours to the one kept',
      () async {
        final a1 = await place(1, olive, 'A1');
        await placements.setColours(a1, {olive}, paintAfter: {olive: s3});
        final all = await steps.watchSteps(kitId).first;
        await steps.mergeSteps(all[1].step, all[2].step);
        final p = await progress();
        expect(p.afterOf(s2).single.partLabel, 'A1');
      },
    );

    test('a step left without zone carries its colours back', () async {
      final a1 = await place(1, olive, 'A1');
      await placements.setColours(a1, {olive}, paintAfter: {olive: s3});
      final zone = (await steps.watchSteps(kitId).first)
          .firstWhere((s) => s.step.id == s3)
          .zones
          .single;
      await steps.deleteZone(zone);
      final colour = (await placements.watchPlacements(kitId).first).single;
      expect(colour.paintAfterStepId, s1);
    });

    test('changing a part keeps when its colours are painted', () async {
      final a1 = await place(1, olive, 'A1');
      await placements.setColours(a1, {olive}, paintAfter: {olive: s2});
      final placement =
          (await placements.watchPlacedParts(kitId).first).single.placement;
      await place(1, black, 'A5');
      await placements.changePart(kitId, placement, 'A5');
      final colours = await placements.watchPlacements(kitId).first;
      expect(
        colours.firstWhere((c) => c.swatchId == olive).paintAfterStepId,
        s2,
      );
      // Choosing again without timing keeps it.
      final a5 = colours.first.placement.id;
      await placements.setColours(a5, {olive, black});
      expect(
        (await placements.watchPlacements(kitId).first)
            .firstWhere((c) => c.swatchId == olive)
            .paintAfterStepId,
        s2,
      );
    });
  });
}
