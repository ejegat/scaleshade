/// Full paint catalogue bundled with the app (`assets/data/paints_catalog.json`,
/// format in `docs/catalogue.md`), imported on top of the starter catalogue.
///
/// The import only adds: a paint already in the database (same brand, range
/// and code) is never changed, so the stock and the paints Eric has keep
/// their rows untouched.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'app_database.dart';

/// Asset path of the full catalogue.
const catalogAsset = 'assets/data/paints_catalog.json';

/// Format version this importer reads.
const catalogSchema = 'scaleshade.paints/1';

/// Reads the bundled catalogue as text.
Future<String> loadBundledCatalog() => rootBundle.loadString(catalogAsset);

/// One paint of the catalogue file, with only the fields stored today.
/// `finish` and `refs` are kept in the file for later (see
/// `docs/decisions.md`).
typedef CatalogPaint = ({
  String brand,
  String range,
  String code,
  String name,
  int color,
});

/// Parses the catalogue file; throws a [FormatException] when its schema is
/// not [catalogSchema] or a paint lacks a field or a valid colour.
List<CatalogPaint> parseCatalog(String json) {
  final data = jsonDecode(json);
  if (data is! Map<String, dynamic> || data['schema'] != catalogSchema) {
    throw const FormatException('Not a $catalogSchema catalogue');
  }
  return [
    for (final paint in data['paints'] as List)
      (
        brand: paint['brand'] as String,
        range: paint['range'] as String,
        code: paint['code'] as String,
        name: paint['name'] as String,
        color: hexToArgb(paint['hex'] as String),
      ),
  ];
}

/// "#RRGGBB" to opaque ARGB (0xFFRRGGBB), as stored in `Paints.color`.
int hexToArgb(String hex) {
  final match = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(hex);
  if (match == null) throw FormatException('Not a #RRGGBB colour', hex);
  return 0xFF000000 | int.parse(match.group(1)!, radix: 16);
}

/// Adds the paints of the catalogue [json] that the database lacks, creating
/// the missing paint brands. Safe to run again: nothing is added twice and
/// nothing existing is modified.
Future<void> importCatalog(AppDatabase db, String json) async {
  final paints = parseCatalog(json);
  final brandIds = {
    for (final brand in await db.select(db.brands).get()) brand.name: brand.id,
  };
  // Brands in the order of the file, after the existing ones.
  for (final paint in paints) {
    if (brandIds.containsKey(paint.brand)) continue;
    brandIds[paint.brand] = await db
        .into(db.brands)
        .insert(BrandsCompanion.insert(name: paint.brand));
  }
  await db.batch((batch) {
    batch.insertAll(db.paints, [
      for (final paint in paints)
        PaintsCompanion.insert(
          brandId: brandIds[paint.brand]!,
          range: paint.range,
          code: paint.code,
          name: paint.name,
          color: paint.color,
        ),
    ], mode: InsertMode.insertOrIgnore);
  });
}
