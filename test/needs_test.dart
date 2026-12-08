import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/catalog/match_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/needs/kit_needs.dart';
import 'package:scaleshade/features/needs/needs_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/scheme.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late StockRepository stock;
  late PaletteRepository palette;
  late NeedsRepository needs;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    stock = StockRepository(db);
    palette = PaletteRepository(db);
    needs = NeedsRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24004',
      scale: '1/24',
      status: KitStatus.preparing,
    );
  });
  tearDown(() => db.close());

  Future<int> paintId(String code) async {
    final entries = await catalog.watchCatalog().first;
    return entries.firstWhere((e) => e.paint.code == code).paint.id;
  }

  Future<int> addSwatch(String code, {bool linked = true}) async =>
      palette.addSwatch(
        kitId: kitId,
        manualCode: code,
        manualPaintId: linked ? await paintId(code) : null,
      );

  Future<KitNeeds> compute() async {
    final entries = await catalog.watchCatalog().first;
    final byId = {for (final e in entries) e.paint.id: e};
    final kit = (await KitRepository(
      db,
    ).watchKits().first).firstWhere((k) => k.id == kitId);
    final scheme = resolveScheme(
      kit: kit,
      swatches: await palette.watchSwatches(kitId).first,
      catalog: byId,
      matches: MatchIndex(await db.select(db.paintMatches).get()),
    );
    return kitNeeds(
      scheme: scheme,
      extras: await needs.watchExtraNeeds(kitId).first,
      catalog: byId,
      consumables: [
        for (final line in await stock.watchStock().first)
          if (line.isConsumable) line.item,
      ],
      placed: await PlacementRepository(db).watchPlacedParts(kitId).first,
    );
  }

  test('palette paints, once each, with their colours and parts', () async {
    await stock.addPaintPots(await paintId('XF-1'), closed: 1);
    final black = await addSwatch('XF-1');
    final black2 = await addSwatch('XF-1');
    await addSwatch('X-2');
    await addSwatch('302 + 378 (50/50)', linked: false);
    await addSwatch('99 puis 731', linked: false);
    await addSwatch('H999', linked: false);
    // Two parts in black.
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    await StepRepository(db)
        .addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final stepId = (await db.select(db.buildSteps).getSingle()).id;
    final placements = PlacementRepository(db);
    for (final (part, swatch) in [
      ('B1', black),
      ('B2', black2),
      ('B1', black2),
    ]) {
      await placements.addPlacement(
        kitId: kitId,
        stepId: stepId,
        pageId: pageId,
        partReference: part,
        swatchId: swatch,
        x: 0.5,
        y: 0.5,
      );
    }

    final n = await compute();
    expect(
      [for (final l in n.fromManual) l.title],
      ['Tamiya XF-1', 'Tamiya X-2'],
    );
    final xf1 = n.fromManual.first;
    expect(xf1.colours, hasLength(2));
    expect(xf1.parts, 2);
    expect(xf1.toBuy, isFalse);
    expect(n.fromManual.last.toBuy, isTrue);
    expect(
      [for (final r in n.mixes) r.swatch.manualCode],
      ['302 + 378 (50/50)', '99 PUIS 731'],
    );
    expect([for (final r in n.unlinked) r.swatch.manualCode], ['H999']);
    expect(n.toBuy, 1);
  });

  test('needs added by hand: paints join the palette line, consumables '
      'are matched with the stock by name', () async {
    await addSwatch('X-2');
    await needs.addPaint(kitId, await paintId('X-2'), note: ' vernis final ');
    await needs.addPaint(kitId, await paintId('XF-2'));
    await needs.addConsumable(kitId, 'Apprêt gris', note: '');
    await needs.addConsumable(kitId, 'Mastic');
    await stock.addConsumable('apprêt GRIS', closed: 1);

    final n = await compute();
    final x2 = n.fromManual.single;
    expect(x2.extras.single.note, 'vernis final');
    expect(
      [for (final l in n.added) l.title],
      ['Tamiya XF-2', 'Apprêt gris', 'Mastic'],
    );
    final primer = n.added[1];
    expect((primer.isConsumable, primer.toBuy), (true, false));
    expect(primer.extras.single.note, isNull);
    expect(n.added[2].toBuy, isTrue);
    expect(n.toBuy, 3);

    // Removing and restoring a need.
    final mastic = n.added[2].extras.single;
    await needs.remove(mastic.id);
    expect((await compute()).added, hasLength(2));
    await needs.restore(mastic);
    expect((await compute()).added, hasLength(3));
  });
}
