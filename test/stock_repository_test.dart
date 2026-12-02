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
    expect(brands.map((b) => b.name), ['Tamiya', 'Vallejo', 'Humbrol']);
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
