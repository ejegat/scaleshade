/// Starter data: paint catalogue of the priority brands (brick 1) and kit
/// brands (brick 2).
///
/// Codes and names come from the manufacturers' colour charts; preview
/// colours are approximations for on-screen recognition only. The full
/// catalogue import is a separate data project (see CLAUDE.md).
library;

import 'package:drift/drift.dart';

import 'app_database.dart';

typedef _StarterPaint = (String code, String name, int color);

typedef _StarterRange = ({
  String brand,
  String range,
  List<_StarterPaint> paints,
});

/// Brands are inserted in this order, which is also their display order.
const List<_StarterRange> _starterCatalog = [
  (
    brand: 'Tamiya',
    range: 'Acrylic Mini',
    paints: [
      ('X-1', 'Black', 0xFF1A1A1A),
      ('X-2', 'White', 0xFFF5F5F2),
      ('X-7', 'Red', 0xFFB3201F),
      ('X-11', 'Chrome Silver', 0xFFC0C2C4),
      ('XF-1', 'Flat Black', 0xFF1F1F1F),
      ('XF-2', 'Flat White', 0xFFEDEBE6),
      ('XF-3', 'Flat Yellow', 0xFFE8C22A),
      ('XF-7', 'Flat Red', 0xFFA82B22),
      ('XF-8', 'Flat Blue', 0xFF2B4A8C),
      ('XF-16', 'Flat Aluminum', 0xFFA9ABAD),
      ('XF-56', 'Metallic Grey', 0xFF6A6C6E),
      ('XF-57', 'Buff', 0xFFC9B48A),
      ('XF-59', 'Desert Yellow', 0xFFC8A46A),
      ('XF-60', 'Dark Yellow', 0xFFB89A5A),
      ('XF-61', 'Dark Green', 0xFF3E4A33),
      ('XF-62', 'Olive Drab', 0xFF5A5A3C),
      ('XF-63', 'German Grey', 0xFF4A4E52),
      ('XF-64', 'Red Brown', 0xFF6B3A2A),
      ('XF-69', 'NATO Black', 0xFF2A2A28),
    ],
  ),
  (
    brand: 'Vallejo',
    range: 'Model Color',
    paints: [
      ('70.882', 'Middlestone', 0xFFB08A4E),
      ('70.887', 'Brown Violet', 0xFF5B5A3E),
      ('70.889', 'USA Olive Drab', 0xFF5E5A3D),
      ('70.893', 'US Dark Green', 0xFF3F4A34),
      ('70.894', 'Russian Green', 0xFF4D5A3A),
      ('70.950', 'Black', 0xFF1A1A1A),
      ('70.951', 'White', 0xFFFAFAF7),
      ('70.953', 'Flat Yellow', 0xFFE6C230),
      ('70.957', 'Flat Red', 0xFFA8261F),
      ('70.962', 'Flat Blue', 0xFF2D4A86),
      ('70.976', 'Buff', 0xFFC8AE84),
      ('70.984', 'Flat Brown', 0xFF5E3B26),
      ('70.995', 'German Grey', 0xFF474B4E),
      ('70.997', 'Silver', 0xFFB8BABC),
    ],
  ),
  (
    brand: 'Humbrol',
    range: 'Enamel',
    paints: [
      ('11', 'Silver', 0xFFB6B8BA),
      ('24', 'Trainer Yellow', 0xFFE3B528),
      ('25', 'Blue', 0xFF2E4D8A),
      ('29', 'Dark Earth', 0xFF6E5A3C),
      ('30', 'Dark Green', 0xFF3C4A30),
      ('33', 'Black', 0xFF1E1E1E),
      ('34', 'White', 0xFFF0EFEA),
      ('60', 'Scarlet', 0xFFA3291F),
      ('66', 'Olive Drab', 0xFF5E5B3E),
      ('67', 'Tank Grey', 0xFF4A4F52),
      ('155', 'Olive Drab', 0xFF5A5A3B),
      ('186', 'Brown', 0xFF6A452C),
    ],
  ),
];

/// Inserts the starter catalogue. Safe to run again: existing brands are
/// reused and existing paints are left untouched.
Future<void> seedStarterCatalog(AppDatabase db) {
  return db.transaction(() async {
    for (final entry in _starterCatalog) {
      final existing = await (db.select(
        db.brands,
      )..where((b) => b.name.equals(entry.brand))).getSingleOrNull();
      final brandId =
          existing?.id ??
          await db
              .into(db.brands)
              .insert(BrandsCompanion.insert(name: entry.brand));
      await db.batch((batch) {
        batch.insertAll(db.paints, [
          for (final (code, name, color) in entry.paints)
            PaintsCompanion.insert(
              brandId: brandId,
              range: entry.range,
              code: code,
              name: name,
              color: color,
            ),
        ], mode: InsertMode.insertOrIgnore);
      });
    }
  });
}

/// Well-known kit manufacturers offered from the start; Eric can delete the
/// ones he does not use.
const _starterKitBrands = [
  'Academy',
  'Airfix',
  'Eduard',
  'Hasegawa',
  'Heller',
  'ICM',
  'Italeri',
  'Meng',
  'Revell',
  'Tamiya',
  'Trumpeter',
  'Zvezda',
];

/// Fills the kit brands with the starter list and the manufacturers already
/// typed on kits. Safe to run again.
Future<void> seedKitBrands(AppDatabase db) async {
  final kits = await db.select(db.kits).get();
  final names = <String, String>{
    for (final name in _starterKitBrands) name.toLowerCase(): name,
  };
  for (final kit in kits) {
    final name = kit.manufacturer.trim();
    if (name.isNotEmpty) names.putIfAbsent(name.toLowerCase(), () => name);
  }
  await db.batch((batch) {
    batch.insertAll(db.kitBrands, [
      for (final name in names.values) KitBrandsCompanion.insert(name: name),
    ], mode: InsertMode.insertOrIgnore);
  });
}
