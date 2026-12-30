import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/stock/decal_sheets.dart';
import 'package:scaleshade/features/variants/variant_repository.dart';

/// Drift shares one stream between queries of the same text, whatever the
/// tables they watch: lists watched together must each see their changes
/// (a new variant was never shown from the kit card, build 27).
void main() {
  test('decals, sheets and variants watched together all follow', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final kitId = await KitRepository(db).addKit(
      name: 'Spitfire',
      manufacturer: 'Airfix',
      reference: 'A1',
      scale: '1/72',
      status: KitStatus.inProgress,
    );
    var sheets = const <SheetEntry>[];
    var names = const <String>[];
    final subscriptions = [
      DecalRepository(db).watchPlacedDecals(kitId).listen((_) {}),
      DecalSheetRepository(db).watchAftermarket().listen((s) => sheets = s),
      VariantRepository(db)
          .watchVariants(kitId)
          .listen((v) => names = [for (final d in v) d.variant.name]),
    ];
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));
    await settle();

    await VariantRepository(db).create(kitId, 'Désert');
    await settle();
    expect(names, ['Désert']);

    final sheetId = await db
        .into(db.decalSheets)
        .insert(
          DecalSheetsCompanion.insert(origin: DecalSheetOrigin.aftermarket),
        );
    await settle();
    expect(sheets.map((s) => s.sheet.id), [sheetId]);

    for (final s in subscriptions) {
      await s.cancel();
    }
  });
}
