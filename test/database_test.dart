import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/starter_catalog.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> addPaint() async {
    final brandId = await db
        .into(db.brands)
        .insert(BrandsCompanion.insert(name: 'Test Brand'));
    return db
        .into(db.paints)
        .insert(
          PaintsCompanion.insert(
            brandId: brandId,
            range: 'Acrylic Mini',
            code: 'XF-1',
            name: 'Flat Black',
            color: 0xFF1F1F1F,
          ),
        );
  }

  test('stock item stores a paint or a consumable with its state', () async {
    final paintId = await addPaint();
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            paintId: Value(paintId),
            state: PotState.opened,
          ),
        );
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            label: const Value('Apprêt gris'),
            state: PotState.empty,
          ),
        );

    final items = await db.select(db.stockItems).get();
    expect(
      [for (final i in items) (i.paintId, i.label, i.state)],
      [(paintId, null, PotState.opened), (null, 'Apprêt gris', PotState.empty)],
    );
  });

  test('starter catalogue includes Mr. Color', () async {
    final brand = await (db.select(
      db.brands,
    )..where((b) => b.name.equals('Mr. Hobby'))).getSingle();
    final paint =
        await (db.select(db.paints)
              ..where((p) => p.brandId.equals(brand.id) & p.code.equals('C28')))
            .getSingle();
    expect(paint.range, 'Mr. Color');
    expect(paint.name, 'Black Iron');
  });

  test('seeding one brand again adds nothing to the others', () async {
    final before = await db.select(db.paints).get();
    await (db.delete(db.paints)..where((p) => p.code.equals('XF-1'))).go();
    await seedStarterCatalog(db, brands: {'Mr. Hobby'});
    final after = await db.select(db.paints).get();
    expect(after.length, before.length - 1);
  });

  test('foreign keys are enforced', () async {
    expect(
      () => db
          .into(db.stockItems)
          .insert(
            StockItemsCompanion.insert(
              paintId: const Value(999),
              state: PotState.closed,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('a new kit is not started and deleting it removes its parts', () async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Spitfire Mk.I',
            manufacturer: 'Tamiya',
            reference: '61119',
            scale: '1/48',
          ),
        );
    await db
        .into(db.parts)
        .insert(
          PartsCompanion.insert(
            kitId: kitId,
            reference: 'B12',
            sprue: const Value('B'),
          ),
        );

    final kit = await db.select(db.kits).getSingle();
    expect(kit.status, KitStatus.notStarted);

    await db.delete(db.kits).go();
    expect(await db.select(db.parts).get(), isEmpty);
  });
}
