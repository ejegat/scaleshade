import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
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

  test('part references are normalised and give their sprue', () {
    expect(normalizePartReference(' b 12 '), 'B12');
    expect(sprueOf('b12'), 'B');
    expect(sprueOf('PE3'), 'PE');
    expect(sprueOf('12'), '');
  });

  test('sprues: letters are unique per kit and sorted', () async {
    await repo.addSprue(kitId, 'c', 10);
    await repo.addSprue(kitId, 'A', 42);
    expect(
      () => repo.addSprue(kitId, 'a', 3),
      throwsA(isA<DuplicateSprueException>()),
    );
    final sprues = await repo.watchSprues(kitId).first;
    expect(sprues.map((s) => s.name), ['A', 'C']);
    await repo.updateSprue(sprues.last, 'B', 12);
    expect((await repo.watchSprues(kitId).first).last.partCount, 12);
  });

  test('sprue names: a letter, or a name kept as typed', () {
    expect(normalizeSprueName(' pe '), 'PE');
    expect(normalizeSprueName('carrosserie  avant'), 'carrosserie avant');
    expect(isLetterSprue('B'), isTrue);
    expect(isLetterSprue('Vis'), isFalse);
    expect(sprueTitle('B'), 'Grappe B');
    expect(sprueTitle('Carrosserie'), 'Carrosserie');
  });

  test('a named sprue holds parts numbered without a letter', () async {
    await steps.addStep(kitId, pageId, (
      left: 0,
      top: 0,
      width: 1,
      height: 0.5,
    ));
    final step = await stepNumber(1);
    final red = await palette.addSwatch(kitId: kitId, manualCode: '31');
    await repo.addSprue(kitId, 'Carrosserie', 30, copies: 2);
    expect(
      () => repo.addSprue(kitId, 'carrosserie', 3),
      throwsA(isA<DuplicateSprueException>()),
    );
    var sprue = (await repo.watchSprues(kitId).first).single;
    expect(sprue.copies, 2);

    // A part read without a sprue, then placed on the named sprue.
    await place(step.step.id, red, '26', 0.2, 0.2);
    expect((await db.select(db.parts).getSingle()).sprue, isNull);
    await repo.addPlacement(
      kitId: kitId,
      stepId: step.step.id,
      pageId: pageId,
      swatchId: red,
      partReference: '26',
      sprue: 'Carrosserie',
      x: 0.3,
      y: 0.3,
    );
    var part = await db.select(db.parts).getSingle();
    expect(part.sprue, 'Carrosserie');
    expect(part.isUnused, isFalse);

    // Renaming the sprue moves its parts; deleting it leaves them without.
    await repo.updateSprue(sprue, 'Caisse', 30);
    expect((await db.select(db.parts).getSingle()).sprue, 'Caisse');
    expect((await repo.watchSprues(kitId).first).single.copies, 2);
    sprue = (await repo.watchSprues(kitId).first).single;
    await repo.deleteSprue(sprue);
    part = await db.select(db.parts).getSingle();
    expect(part.sprue, isNull);
  });

  test('a lettered part keeps its letter when its sprue goes', () async {
    await steps.addStep(kitId, pageId, (
      left: 0,
      top: 0,
      width: 1,
      height: 0.5,
    ));
    final step = await stepNumber(1);
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    await repo.addSprue(kitId, 'b', 14);
    await place(step.step.id, grey, 'b12', 0.2, 0.2);
    await repo.deleteSprue((await repo.watchSprues(kitId).first).single);
    expect((await db.select(db.parts).getSingle()).sprue, 'B');
  });

  test(
    'a sprue zone is drawn, moved, cleared, and lost with its page',
    () async {
      const rect = (left: 0.1, top: 0.2, width: 0.3, height: 0.2);
      final id = await repo.addSprue(
        kitId,
        'A',
        20,
        pageId: pageId,
        zone: rect,
      );
      Future<Sprue> sprue() =>
          repo.watchSprues(kitId).first.then((l) => l.single);
      expect(sprueZone(await sprue()), rect);
      await repo.setSprueZone(id, pageId, (
        left: 0.5,
        top: 0.5,
        width: 0.2,
        height: 0.1,
      ));
      expect(sprueZone(await sprue())?.left, 0.5);
      await repo.setSprueZone(id, null, null);
      expect(sprueZone(await sprue()), isNull);

      await repo.setSprueZone(id, pageId, rect);
      await (db.delete(db.manualPages)..where((p) => p.id.equals(pageId))).go();
      final lost = await sprue();
      expect(lost.pageId, isNull);
      expect(sprueZone(lost), isNull);
    },
  );

  test('the sprue plan page is forgotten when the page is deleted', () async {
    await repo.setSpruePlanPage(kitId, pageId);
    var kit = await (db.select(db.kits)).getSingle();
    expect(kit.spruePlanPageId, pageId);
    await (db.delete(db.manualPages)..where((p) => p.id.equals(pageId))).go();
    kit = await (db.select(db.kits)).getSingle();
    expect(kit.spruePlanPageId, isNull);
  });

  test('placements share parts, which go once unused', () async {
    await steps.addStep(kitId, pageId, (
      left: 0,
      top: 0,
      width: 1,
      height: 0.5,
    ));
    final step = await stepNumber(1);
    final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    await place(step.step.id, grey, 'b12', 0.2, 0.2);
    await place(step.step.id, black, 'B12', 0.3, 0.2);
    expect(await db.select(db.parts).get(), hasLength(1));

    var placed = await repo.watchPlacements(kitId).first;
    expect(placed, hasLength(2));
    await repo.updatePlacement(kitId, placed.first, partReference: 'C3');
    expect((await db.select(db.parts).get()).map((p) => p.reference).toSet(), {
      'B12',
      'C3',
    });

    placed = await repo.watchPlacements(kitId).first;
    for (final p in placed) {
      await repo.deletePlacement(p);
    }
    expect(await db.select(db.parts).get(), isEmpty);
  });

  test('cutting or merging steps keeps the placed colours', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final swatch = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    await place(step.step.id, swatch, 'A1', 0.5, 0.2);
    await place(step.step.id, swatch, 'A2', 0.5, 0.8);

    await steps.splitZone(step.zones.single, horizontal: true, at: 0.5);
    final first = await stepNumber(1);
    final second = await stepNumber(2);
    var placed = await repo.watchPlacements(kitId).first;
    expect(
      {for (final p in placed) p.partLabel: p.placement.stepId},
      {'A1': first.step.id, 'A2': second.step.id},
    );

    await steps.mergeSteps(first.step, second.step);
    placed = await repo.watchPlacements(kitId).first;
    expect(placed, hasLength(2));
    expect(placed.map((p) => p.placement.stepId).toSet(), {first.step.id});
  });

  test('"to paint before" lists unpainted parts by colour', () async {
    await steps.addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = await stepNumber(1);
    final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final olive = await palette.addSwatch(kitId: kitId, manualCode: 'XF-62');
    await place(step.step.id, olive, 'B14', 0.1, 0.1);
    await place(step.step.id, olive, 'B12', 0.2, 0.1);
    await place(step.step.id, black, 'C3', 0.3, 0.1);
    final painted = await place(step.step.id, black, 'A7', 0.4, 0.1);
    await (db.update(db.placements)..where((p) => p.id.equals(painted))).write(
      const PlacementsCompanion(isPainted: Value(true)),
    );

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
}
