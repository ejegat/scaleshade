import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';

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

  test('stock item stores pots, open pots and usual flag', () async {
    final paintId = await addPaint();
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            paintId: paintId,
            potCount: const Value(2),
            openCount: const Value(1),
            isUsual: const Value(true),
          ),
        );

    final item = await db.select(db.stockItems).getSingle();
    expect(item.potCount, 2);
    expect(item.openCount, 1);
    expect(item.isUsual, isTrue);
  });

  test('foreign keys are enforced', () async {
    expect(
      () => db
          .into(db.stockItems)
          .insert(StockItemsCompanion.insert(paintId: 999)),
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
          PartsCompanion.insert(kitId: kitId, reference: 'B12', sprue: 'B'),
        );

    final kit = await db.select(db.kits).getSingle();
    expect(kit.status, KitStatus.notStarted);

    await db.delete(db.kits).go();
    expect(await db.select(db.parts).get(), isEmpty);
  });
}
