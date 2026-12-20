import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';

void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late StockRepository stock;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    stock = StockRepository(db);
  });
  tearDown(() => db.close());

  Future<CatalogEntry> paint(String code) async {
    final entries = await catalog.watchCatalog().first;
    return entries.firstWhere((e) => e.paint.code == code);
  }

  Future<StockItem> itemOf(int paintId) => (db.select(
    db.stockItems,
  )..where((s) => s.paintId.equals(paintId))).getSingle();

  test('a new database contains the starter catalogue', () async {
    final brands = await catalog.watchBrands().first;
    expect(brands.map((b) => b.name), [
      'Tamiya',
      'Vallejo',
      'Humbrol',
      'Mr. Hobby',
    ]);
    final xf62 = await paint('XF-62');
    expect(xf62.brand.name, 'Tamiya');
    expect(xf62.stock, isNull);
  });

  test(
    'one entry per paint: pots added, opened, finished; 0 pot stays',
    () async {
      final black = (await paint('70.950')).paint.id;
      await stock.addPaintPots(black, closed: 2);
      await stock.addPaintPots(black, closed: 1, opened: 1);
      var item = await itemOf(black);
      expect((item.closedCount, item.openedCount, item.total), (3, 1, 4));
      expect(stockText(item), '4 pots dont 1 ouvert');
      expect(await db.select(db.stockItems).get(), hasLength(1));

      // "Pot ouvert": a closed pot becomes an opened one.
      expect(await stock.openPot(black), OpenPotResult.opened);
      item = await itemOf(black);
      expect((item.closedCount, item.openedCount), (2, 2));

      // "Pot terminé": opened pots first, then closed ones.
      await stock.finishPot(black);
      await stock.finishPot(black);
      item = (await stock.finishPot(black))!;
      expect((item.closedCount, item.openedCount), (1, 0));
      expect(stockText(item), '1 pot fermé');
      item = (await stock.finishPot(black))!;
      expect(await stock.finishPot(black), isNull);

      final line = (await stock.watchStock().first).single;
      expect(line.label, 'Vallejo 70.950');
      expect(hasPot(line.item), isFalse);
      expect(stockText(line.item), 'vide');
      expect(stockText(null), 'pas en stock');

      // No closed pot: "Pot ouvert" adds an opened one.
      expect(await stock.openPot(black), OpenPotResult.added);
      expect(stockText(await itemOf(black)), '1 pot ouvert');

      await stock.setCounts(line.item.id, closed: 2, opened: -1);
      item = await itemOf(black);
      expect((item.closedCount, item.openedCount), (2, 0));
      expect(stockText(item), '2 pots fermés');
    },
  );

  test(
    'consumables: named once, after the paints, removed and put back',
    () async {
      await stock.addPaintPots((await paint('XF-1')).paint.id, closed: 1);
      final id = await stock.addConsumable(' Apprêt gris ', closed: 1);
      await stock.addConsumable('Vernis mat', opened: 1);
      expect(
        () => stock.addConsumable('APPRET  gris'),
        throwsA(isA<DuplicateConsumableException>()),
      );
      var lines = await stock.watchStock().first;
      expect(
        [for (final l in lines) (l.label, l.isConsumable)],
        [('Tamiya XF-1', false), ('Apprêt gris', true), ('Vernis mat', true)],
      );
      expect(lines[1].matches('appret'), isTrue);

      await stock.updateConsumable(
        id,
        label: 'Apprêt gris clair',
        kind: ConsumableKind.none,
      );
      final item = (await stock.watchStock().first)[1].item;
      await stock.remove(item.id);
      expect(await stock.watchStock().first, hasLength(2));
      await stock.restore(item);
      lines = await stock.watchStock().first;
      expect(lines[1].label, 'Apprêt gris clair');
    },
  );

  test(
    'an article in stock loses its purchase marks, an empty one keeps them',
    () async {
      final black = (await paint('XF-1')).paint.id;
      final red = (await paint('XF-7')).paint.id;
      for (final id in [black, red]) {
        await db
            .into(db.purchaseMarks)
            .insert(PurchaseMarksCompanion.insert(paintId: Value(id)));
      }
      for (final label in ['Apprêt gris', 'Colle']) {
        await db
            .into(db.purchaseMarks)
            .insert(PurchaseMarksCompanion.insert(label: Value(label)));
      }
      await stock.addPaintPots(red);
      await stock.addPaintPots(black, closed: 1);
      // Same name, case and accents ignored.
      await stock.addConsumablePots('APPRET GRIS', closed: 2);
      final colle = await stock.addConsumable('colle');
      var left = await db.select(db.purchaseMarks).get();
      expect([for (final m in left) m.paintId ?? m.label], [red, 'Colle']);
      await stock.setCounts(colle, closed: 1, opened: 0);
      left = await db.select(db.purchaseMarks).get();
      expect(left.single.paintId, red);
      // "Reçu" again: pots added to the same consumable.
      await stock.addConsumablePots('Apprêt gris', closed: 1);
      final lines = await stock.watchStock().first;
      expect(
        lines.where((l) => l.isConsumable).map((l) => l.item.closedCount),
        [3, 1],
      );
    },
  );

  test('a missing reference can be added once to the catalogue', () async {
    final brandId = await catalog.addBrand('ammo by mig');
    expect(await catalog.addBrand('AMMO BY MIG'), brandId);

    final id = await catalog.addPaint(
      brandId: brandId,
      range: 'Acrylic',
      code: ' a.mig-050 ',
      name: 'Matt Black',
      color: 0xFF1A1A1A,
    );
    final saved = await (db.select(
      db.paints,
    )..where((p) => p.id.equals(id))).getSingle();
    expect(saved.code, 'A.MIG-050');

    // Same range typed in lower case: reuses "Acrylic".
    await catalog.addPaint(
      brandId: brandId,
      range: 'acrylic',
      code: 'a.mig-051',
      name: 'Matt White',
      color: 0xFFF0F0F0,
    );
    final ranges = (await db.select(db.paints).get())
        .where((p) => p.brandId == brandId)
        .map((p) => p.range)
        .toSet();
    expect(ranges, {'Acrylic'});

    expect(
      () => catalog.addPaint(
        brandId: brandId,
        range: 'acrylic',
        code: 'a.mig-050',
        name: 'Other',
        color: 0xFF000000,
      ),
      throwsA(isA<DuplicatePaintException>()),
    );
  });

  test('a reference can be corrected, but not into a duplicate', () async {
    final xf62 = await paint('XF-62');
    await catalog.updatePaint(
      id: xf62.paint.id,
      brandId: xf62.brand.id,
      range: 'acrylic mini',
      code: 'xf-62',
      name: 'Olive Drab (corrigé)',
      color: 0xFF000000,
    );
    final updated = await paint('XF-62');
    expect(updated.paint.name, 'Olive Drab (corrigé)');
    expect(updated.paint.range, 'Acrylic Mini');

    expect(
      () => catalog.updatePaint(
        id: xf62.paint.id,
        brandId: xf62.brand.id,
        range: 'Acrylic Mini',
        code: 'XF-63',
        name: 'Clash',
        color: 0xFF000000,
      ),
      throwsA(isA<DuplicatePaintException>()),
    );
  });

  test(
    'deleting a reference also removes it from stock and shopping',
    () async {
      final black = (await paint('XF-1')).paint.id;
      await stock.addPaintPots(black, closed: 1);
      await db
          .into(db.purchaseMarks)
          .insert(PurchaseMarksCompanion.insert(paintId: Value(black)));

      await catalog.deletePaint(black);

      final codes = (await catalog.watchCatalog().first).map(
        (e) => e.paint.code,
      );
      expect(codes, isNot(contains('XF-1')));
      expect(await stock.watchStock().first, isEmpty);
      expect(await db.select(db.purchaseMarks).get(), isEmpty);
    },
  );

  test('a reference used by a kit palette cannot be deleted', () async {
    final olive = (await paint('XF-62')).paint.id;
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Kit',
            manufacturer: 'Tamiya',
            reference: '1',
            scale: '1/48',
          ),
        );
    await db
        .into(db.paletteSwatches)
        .insert(
          PaletteSwatchesCompanion.insert(
            kitId: kitId,
            number: 1,
            manualCode: 'XF-62',
            paintId: Value(olive),
          ),
        );
    expect(
      () => catalog.deletePaint(olive),
      throwsA(isA<PaintInUseException>()),
    );
  });

  test('a brand can be renamed, but not to another brand name', () async {
    final tamiya = (await paint('XF-1')).brand.id;
    await catalog.renameBrand(tamiya, 'Tamiya Inc.');
    expect((await paint('XF-1')).brand.name, 'Tamiya Inc.');
    expect(
      () => catalog.renameBrand(tamiya, 'vallejo'),
      throwsA(isA<DuplicateNameException>()),
    );
  });

  test('deleting a brand removes its paints and their stock', () async {
    final xf1 = await paint('XF-1');
    await stock.addPaintPots(xf1.paint.id, closed: 1);
    final vallejoBlack = (await paint('70.950')).paint.id;
    await stock.addPaintPots(vallejoBlack, closed: 1);

    await catalog.deleteBrand(xf1.brand.id);

    final brands = await catalog.watchBrands().first;
    expect(brands.map((b) => b.name), ['Vallejo', 'Humbrol', 'Mr. Hobby']);
    final entries = await catalog.watchCatalog().first;
    expect(entries.where((e) => e.brand.id == xf1.brand.id), isEmpty);
    final stockLines = await stock.watchStock().first;
    expect(stockLines.map((e) => e.paint!.paint.code), ['70.950']);
  });

  test('a range can be renamed and deleted', () async {
    final vallejo = (await paint('70.950')).brand.id;
    final otherId = await catalog.addPaint(
      brandId: vallejo,
      range: 'Model Air',
      code: '71.001',
      name: 'White',
      color: 0xFFFFFFFF,
    );
    expect(
      () => catalog.renameRange(vallejo, 'Model Air', 'model color'),
      throwsA(isA<DuplicateNameException>()),
    );

    await catalog.renameRange(vallejo, 'Model Color', 'Model Colour');
    expect((await paint('70.950')).paint.range, 'Model Colour');

    await catalog.deleteRange(vallejo, 'Model Colour');
    final vallejoPaints = (await catalog.watchCatalog().first).where(
      (e) => e.brand.id == vallejo,
    );
    expect(vallejoPaints.map((e) => e.paint.id), [otherId]);
  });
}
