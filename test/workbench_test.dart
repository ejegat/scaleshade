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
}
