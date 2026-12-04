import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/stock/pot_status.dart';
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

  test('adding pots twice adds up on the same stock line', () async {
    final black = await paint('70.950');
    await stock.addPots(
      paintId: black.paint.id,
      count: 1,
      openCount: 1,
      isUsual: false,
    );
    await stock.addPots(
      paintId: black.paint.id,
      count: 2,
      openCount: 0,
      isUsual: true,
    );

    final item = await itemOf(black.paint.id);
    expect(item.potCount, 3);
    expect(item.openCount, 1);
    expect(item.isUsual, isTrue);
    expect(await stock.watchStock().first, hasLength(1));
  });

  test('opening the last new pot of a usual colour asks to restock', () async {
    final white = (await paint('70.951')).paint.id;
    await stock.addPots(paintId: white, count: 2, openCount: 0, isUsual: true);

    expect(await stock.openPot(white), isFalse);
    expect(await stock.openPot(white), isTrue);
    // No new pot left: nothing more to open.
    expect(await stock.openPot(white), isFalse);
    expect((await itemOf(white)).openCount, 2);
  });

  test('opening the last new pot of an ordinary colour does not ask', () async {
    final grey = (await paint('XF-63')).paint.id;
    await stock.addPots(paintId: grey, count: 1, openCount: 0, isUsual: false);
    expect(await stock.openPot(grey), isFalse);
  });

  test('finishing a pot removes an open one and keeps the line', () async {
    final red = (await paint('XF-7')).paint.id;
    await stock.addPots(paintId: red, count: 2, openCount: 1, isUsual: true);

    await stock.finishPot(red);
    var item = await itemOf(red);
    expect((item.potCount, item.openCount), (1, 0));

    await stock.finishPot(red);
    item = await itemOf(red);
    expect((item.potCount, item.openCount), (0, 0));
    expect(item.isUsual, isTrue);
    expect(potStatus(item).text, 'épuisé');
  });

  test('a colour that is not usual leaves the stock at 0 pot', () async {
    final grey = (await paint('XF-63')).paint.id;
    final blue = (await paint('XF-8')).paint.id;
    final usual = (await paint('XF-2')).paint.id;
    await stock.addPots(paintId: grey, count: 1, openCount: 1, isUsual: false);
    await stock.addPots(paintId: blue, count: 2, openCount: 0, isUsual: false);
    await stock.addPots(paintId: usual, count: 1, openCount: 0, isUsual: true);

    expect(await stock.finishPot(grey), isTrue);
    expect(
      await stock.edit(
        paintId: blue,
        potCount: 0,
        openCount: 0,
        isUsual: false,
      ),
      isTrue,
    );
    expect(await stock.finishPot(usual), isFalse);

    final lines = await stock.watchStock().first;
    expect(lines.map((e) => e.paint.code), ['XF-2']);
    expect(await db.select(db.stockItems).get(), hasLength(1));
  });

  test('restock adds the paint to the shopping list only once', () async {
    final black = (await paint('XF-1')).paint.id;
    await stock.addToShoppingList(black);
    await stock.addToShoppingList(black);

    final lines = await db.select(db.shoppingItems).get();
    expect(lines, hasLength(1));
    expect(lines.single.origin, ShoppingOrigin.restock);
  });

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
      await stock.addPots(
        paintId: black,
        count: 2,
        openCount: 0,
        isUsual: true,
      );
      await stock.addToShoppingList(black);

      await catalog.deletePaint(black);

      final codes = (await catalog.watchCatalog().first).map(
        (e) => e.paint.code,
      );
      expect(codes, isNot(contains('XF-1')));
      expect(await stock.watchStock().first, isEmpty);
      expect(await db.select(db.shoppingItems).get(), isEmpty);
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
    await stock.addPots(
      paintId: xf1.paint.id,
      count: 1,
      openCount: 0,
      isUsual: false,
    );
    final vallejoBlack = (await paint('70.950')).paint.id;
    await stock.addPots(
      paintId: vallejoBlack,
      count: 1,
      openCount: 0,
      isUsual: false,
    );

    await catalog.deleteBrand(xf1.brand.id);

    final brands = await catalog.watchBrands().first;
    expect(brands.map((b) => b.name), ['Vallejo', 'Humbrol', 'Mr. Hobby']);
    final entries = await catalog.watchCatalog().first;
    expect(entries.where((e) => e.brand.id == xf1.brand.id), isEmpty);
    final stockLines = await stock.watchStock().first;
    expect(stockLines.map((e) => e.paint.code), ['70.950']);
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

  test('pot status text follows screen 9', () {
    StockItem item(int pots, int open, {bool usual = false}) => StockItem(
      id: 1,
      paintId: 1,
      potCount: pots,
      openCount: open,
      isUsual: usual,
    );
    expect(potStatus(item(2, 0)).text, 'neufs');
    expect(potStatus(item(1, 0)).text, 'neuf');
    expect(potStatus(item(2, 1)).text, 'dont 1 ouvert');
    expect(potStatus(item(1, 1)).text, 'ouvert');
    final noReserve = potStatus(item(1, 1, usual: true));
    expect(noReserve.text, "ouvert · aucun d'avance");
    expect(noReserve.warning, isTrue);
  });
}
