import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/shopping/shopping_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';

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
  );

  Future<int> stepId(int number) async => (await steps.watchSteps(kitId).first)
      .firstWhere((s) => s.step.number == number)
      .step
      .id;

  Future<int> place(
    int step,
    int swatch,
    String part, {
    bool painted = false,
  }) async {
    final id = await placements.addPlacement(
      kitId: kitId,
      stepId: await stepId(step),
      pageId: pageId,
      swatchId: swatch,
      partReference: part,
      x: 0.5,
      y: 0.5,
    );
    if (painted) await placements.setPainted([id], true);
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
          .firstWhere(
            (x) => x.part.reference == 'C8' && x.placement.swatchId == black,
          );
      final c8Olive = p
          .placementsOf(await stepId(2))
          .firstWhere(
            (x) => x.part.reference == 'C8' && x.placement.swatchId == olive,
          );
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

  test('shopping lines can be removed and put back', () async {
    final shopping = ShoppingRepository(db);
    final xf1 = await (db.select(
      db.paints,
    )..where((p) => p.code.equals('XF-1'))).getSingle();
    await StockRepository(db).addToShoppingList(xf1.id);
    final item = (await shopping.watchItems().first).single;
    expect(item.paintId, xf1.id);
    await shopping.remove(item.id);
    expect(await shopping.watchItems().first, isEmpty);
    await shopping.restore(item);
    expect((await shopping.watchItems().first).single.id, item.id);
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

  test('a paint is needed while a kit in progress has it unpainted', () async {
    final stock = StockRepository(db);
    final xf62 = await (db.select(
      db.paints,
    )..where((p) => p.code.equals('XF-62'))).getSingle();
    // Not in the palette: not needed.
    expect(await stock.isNeededByKitInProgress(xf62.id), isFalse);

    final swatch = await palette.addSwatch(
      kitId: kitId,
      manualCode: 'XF-62',
      manualPaintId: xf62.id,
    );
    // In the palette but not placed yet: needed.
    expect(await stock.isNeededByKitInProgress(xf62.id), isTrue);

    final id = await place(1, swatch, 'A1');
    expect(await stock.isNeededByKitInProgress(xf62.id), isTrue);
    await placements.setPainted([id], true);
    expect(await stock.isNeededByKitInProgress(xf62.id), isFalse);

    // A kit not in progress does not count.
    await placements.setPainted([id], false);
    await (db.update(db.kits)..where((k) => k.id.equals(kitId))).write(
      const KitsCompanion(status: Value(KitStatus.notStarted)),
    );
    expect(await stock.isNeededByKitInProgress(xf62.id), isFalse);
  });
}
