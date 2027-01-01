import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/catalog_import.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';

import 'support/schema_undo.dart';

/// A small catalogue: a new brand, a new paint in a starter brand, and a
/// starter paint with another name and colour (must not change).
final _smallCatalog = jsonEncode({
  'schema': catalogSchema,
  'paints': [
    {
      'brand': 'Revell',
      'range': 'Email Color',
      'code': '302',
      'name': 'Black',
      'hex': '#141519',
      'finish': 'Silk',
      'refs': ['RAL 9005'],
      'source': 'revell.de+arcturus',
      'colorEstimated': true,
    },
    {
      'brand': 'Revell',
      'range': 'Email Color',
      'code': '9',
      'name': 'Anthracite',
      'hex': '#3c3c3c',
    },
    {
      'brand': 'Tamiya',
      'range': 'Acrylic Mini',
      'code': 'XF-85',
      'name': 'Rubber Black',
      'hex': '#2F2F30',
    },
    {
      'brand': 'Tamiya',
      'range': 'Acrylic Mini',
      'code': 'XF-1',
      'name': 'Other Name',
      'hex': '#FF0000',
    },
  ],
});

String _realCatalog() => File(catalogAsset).readAsStringSync();

Future<Paint> _paint(AppDatabase db, String brand, String code) async {
  final query = db.select(db.paints).join([
    innerJoin(db.brands, db.brands.id.equalsExp(db.paints.brandId)),
  ])..where(db.brands.name.equals(brand) & db.paints.code.equals(code));
  return (await query.getSingle()).readTable(db.paints);
}

void main() {
  test('hex colours become opaque ARGB', () {
    expect(hexToArgb('#141519'), 0xFF141519);
    expect(hexToArgb('#3c3c3c'), 0xFF3C3C3C);
    expect(() => hexToArgb('141519'), throwsFormatException);
    expect(() => hexToArgb('#1415'), throwsFormatException);
  });

  test('a file of another schema is refused', () {
    expect(
      () => parseCatalog(jsonEncode({'schema': 'other/1', 'paints': []})),
      throwsFormatException,
    );
  });

  test('import adds brands and paints, never changes existing ones', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final before = await db.select(db.paints).get();
    final xf1 = await _paint(db, 'Tamiya', 'XF-1');

    await importCatalog(db, _smallCatalog);

    final revell = await (db.select(
      db.brands,
    )..where((b) => b.name.equals('Revell'))).get();
    expect(revell, hasLength(1));
    final black = await _paint(db, 'Revell', '302');
    expect(
      (black.range, black.name, black.color),
      ('Email Color', 'Black', 0xFF141519),
    );
    expect((await _paint(db, 'Revell', '9')).color, 0xFF3C3C3C);
    expect((await _paint(db, 'Tamiya', 'XF-85')).name, 'Rubber Black');
    expect(await _paint(db, 'Tamiya', 'XF-1'), xf1);
    final after = await db.select(db.paints).get();
    expect(after, hasLength(before.length + 3));

    // A second run adds nothing and changes nothing.
    await importCatalog(db, _smallCatalog);
    expect(await db.select(db.paints).get(), after);
    expect(await db.select(db.brands).get(), hasLength(5));
  });

  test('the bundled catalogue parses: 2 489 paints, unique keys', () {
    final paints = parseCatalog(_realCatalog());
    expect(paints, hasLength(2489));
    final keys = {for (final p in paints) (p.brand, p.range, p.code)};
    expect(keys, hasLength(paints.length));
    expect(
      {for (final p in paints) p.brand},
      {'Tamiya', 'Vallejo', 'Mr. Hobby', 'Revell', 'Citadel'},
    );
    final citadel = paints.where((p) => p.brand == 'Citadel').toList();
    expect(citadel, hasLength(374));
    // No number on Citadel pots: the code is the name.
    expect(citadel.every((p) => p.code == p.name), isTrue);
    expect(
      {for (final p in citadel) p.range},
      {
        'Base',
        'Layer',
        'Shade',
        'Contrast',
        'Dry',
        'Technical',
        'Air',
        'Spray',
      },
    );
  });

  test('a new database gets the starter and the full catalogue', () async {
    final db = AppDatabase(NativeDatabase.memory(), () async => _realCatalog());
    addTearDown(db.close);
    final black = await _paint(db, 'Revell', '302');
    expect(black.name, 'Black');
    // Humbrol comes from the starter catalogue only.
    expect((await _paint(db, 'Humbrol', '33')).name, 'Black');
    expect((await _paint(db, 'Mr. Hobby', 'C28')).name, 'Steel');
    final humbrol = await (db.select(db.paints).join([
      innerJoin(db.brands, db.brands.id.equalsExp(db.paints.brandId)),
    ])..where(db.brands.name.equals('Humbrol'))).get();
    expect(await db.select(db.paints).get(), hasLength(2489 + humbrol.length));
  });

  test('28 → 29: full catalogue, five names, stock untouched', () async {
    final dir = Directory.systemTemp.createTempSync('scaleshade_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    // A base of version 28: old names, a starter paint deleted, a pot.
    for (final (code, name) in [
      ('70.887', 'Brown Violet'),
      ('C28', 'Black Iron'),
    ]) {
      await db.customStatement('UPDATE paints SET name = ? WHERE code = ?', [
        name,
        code,
      ]);
    }
    await db.customStatement("DELETE FROM paints WHERE code = 'X-7'");
    final xf1 = await _paint(db, 'Tamiya', 'XF-1');
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            paintId: Value(xf1.id),
            closedCount: const Value(2),
          ),
        );
    await undoVersion32(db);
    await db.customStatement('PRAGMA user_version = 28');
    await db.close();

    db = AppDatabase(NativeDatabase(file), () async => _realCatalog());
    expect((await _paint(db, 'Vallejo', '70.887')).name, 'US Olive Drab');
    expect((await _paint(db, 'Vallejo', '70.882')).name, 'Middle Stone');
    expect((await _paint(db, 'Mr. Hobby', 'C28')).name, 'Steel');
    expect((await _paint(db, 'Tamiya', 'X-7')).name, isNotEmpty);
    expect((await _paint(db, 'Revell', '302')).color, 0xFF141519);
    expect(await _paint(db, 'Tamiya', 'XF-1'), xf1);
    final stock = await db.select(db.stockItems).getSingle();
    expect((stock.paintId, stock.closedCount), (xf1.id, 2));
    await db.close();
  });
  test('29 → 30: swatches without a paint get the catalogue one', () async {
    final dir = Directory.systemTemp.createTempSync('scaleshade_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file), () async => _realCatalog());
    final kits = KitRepository(db);
    final palette = PaletteRepository(db);
    Future<int> kit(String maker) => kits.addKit(
      name: maker,
      manufacturer: maker,
      reference: '1',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    final shelby = await kit('Revell');
    final mercedes = await kit('Tamiya');
    final xf1 = await _paint(db, 'Tamiya', 'XF-1');
    final swatches = {
      for (final (kitId, code) in [
        (shelby, '302'),
        (shelby, '302 + 378 (50/50)'),
        (mercedes, 'TS-76'),
        (mercedes, '302'),
        (mercedes, 'C215'),
      ])
        '$code@$kitId': await palette.addSwatch(kitId: kitId, manualCode: code),
    };
    final linked = await palette.addSwatch(
      kitId: mercedes,
      manualCode: 'XF-2',
      manualPaintId: xf1.id,
    );
    await undoVersion32(db);
    await db.customStatement('PRAGMA user_version = 29');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    Future<int?> paintOf(int swatchId) async => (await (db.select(
      db.paletteSwatches,
    )..where((s) => s.id.equals(swatchId))).getSingle()).manualPaintId;
    expect(
      await paintOf(swatches['302@$shelby']!),
      (await _paint(db, 'Revell', '302')).id,
    );
    expect(
      await paintOf(swatches['TS-76@$mercedes']!),
      (await _paint(db, 'Tamiya', 'TS-76')).id,
    );
    // A mix, a bare number outside a Revell kit, an unknown code: no paint.
    expect(await paintOf(swatches['302 + 378 (50/50)@$shelby']!), isNull);
    expect(await paintOf(swatches['302@$mercedes']!), isNull);
    expect(await paintOf(swatches['C215@$mercedes']!), isNull);
    // A swatch already linked keeps its paint.
    expect(await paintOf(linked), xf1.id);
    await db.close();
  });

  test('30 → 31: Citadel comes in, nothing else changes', () async {
    final dir = Directory.systemTemp.createTempSync('scaleshade_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    // A base of version 30: the catalogue file before Citadel.
    final full = jsonDecode(_realCatalog()) as Map<String, dynamic>;
    final withoutCitadel = jsonEncode({
      ...full,
      'paints': [
        for (final p in full['paints'] as List)
          if (p['brand'] != 'Citadel') p,
      ],
    });
    var db = AppDatabase(NativeDatabase(file), () async => withoutCitadel);
    final kits = KitRepository(db);
    final palette = PaletteRepository(db);
    final warhammer = await kits.addKit(
      name: 'Space Marine',
      manufacturer: 'Games Workshop',
      reference: '48-75',
      scale: '28 mm',
      status: KitStatus.preparing,
    );
    final nulnOil = await palette.addSwatch(
      kitId: warhammer,
      manualCode: 'nuln oil',
    );
    final xf1 = await _paint(db, 'Tamiya', 'XF-1');
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            paintId: Value(xf1.id),
            openedCount: const Value(1),
          ),
        );
    final before = await db.select(db.paints).get();
    final brandsBefore = await db.select(db.brands).get();
    await undoVersion32(db);
    await db.customStatement('PRAGMA user_version = 30');
    await db.close();

    db = AppDatabase(NativeDatabase(file), () async => _realCatalog());
    final after = await db.select(db.paints).get();
    final beforeIds = {for (final p in before) p.id};
    // Every paint of before is still there, unchanged.
    expect(after.where((p) => beforeIds.contains(p.id)).toList(), before);
    final added = after.where((p) => !beforeIds.contains(p.id)).toList();
    expect(added, hasLength(374));
    final citadel = (await db.select(db.brands).get()).singleWhere(
      (b) => b.name == 'Citadel',
    );
    expect(
      await db.select(db.brands).get(),
      hasLength(brandsBefore.length + 1),
    );
    expect(added.every((p) => p.brandId == citadel.id), isTrue);
    final stock = await db.select(db.stockItems).getSingle();
    expect((stock.paintId, stock.openedCount), (xf1.id, 1));

    // The swatch typed "nuln oil" (stored "NULN OIL") gets Citadel's.
    final swatch = await (db.select(
      db.paletteSwatches,
    )..where((s) => s.id.equals(nulnOil))).getSingle();
    final paint = added.singleWhere((p) => p.id == swatch.manualPaintId);
    expect(
      (paint.range, paint.code, paint.name),
      ('Shade', 'Nuln Oil', 'Nuln Oil'),
    );
    await db.close();
  });

  test('no name of the catalogue is a file name', () {
    final full = jsonDecode(_realCatalog()) as Map<String, dynamic>;
    final image = RegExp(r'\.(jpe?g|png|webp|gif)$', caseSensitive: false);
    expect([
      for (final p in full['paints'] as List)
        if (image.hasMatch(p['name'] as String)) p['name'],
    ], isEmpty);
  });

  test('37 → 38: the ".jpeg" names are cleaned, nothing else', () async {
    final dir = Directory.systemTemp.createTempSync('scaleshade_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    Future<String> catalogue() async => _realCatalog();
    var db = AppDatabase(NativeDatabase(file), catalogue);
    final clean = await db.select(db.paints).get();
    await db.customStatement(
      "UPDATE paints SET name = name || '.jpeg' "
      "WHERE code IN ('LP-17', 'LP-18', 'LP-26')",
    );
    expect((await _paint(db, 'Tamiya', 'LP-18')).name, 'Dull red.jpeg');
    await undoVersion39(db);
    await db.customStatement('PRAGMA user_version = 37');
    await db.close();

    db = AppDatabase(NativeDatabase(file), catalogue);
    expect(await db.select(db.paints).get(), clean);
    expect((await _paint(db, 'Tamiya', 'LP-18')).name, 'Dull red');
    await db.close();
  });

  test('a Games Workshop kit prefers Citadel for a shared code', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await importCatalog(
      db,
      jsonEncode({
        'schema': catalogSchema,
        'paints': [
          for (final brand in ['Vallejo', 'Citadel'])
            {
              'brand': brand,
              'range': 'Shade',
              'code': 'Nuln Oil',
              'name': 'Nuln Oil',
              'hex': '#1F1F1F',
            },
        ],
      }),
    );
    final kits = KitRepository(db);
    final palette = PaletteRepository(db);
    final swatches = <String, int>{};
    for (final maker in ['Games Workshop', 'Citadel', 'Warhammer', 'Tamiya']) {
      final kitId = await kits.addKit(
        name: maker,
        manufacturer: maker,
        reference: '1',
        scale: '1/24',
        status: KitStatus.preparing,
      );
      swatches[maker] = await palette.addSwatch(
        kitId: kitId,
        manualCode: 'nuln oil',
      );
    }
    await linkSwatchesToCatalog(db);
    final vallejo = await _paint(db, 'Vallejo', 'Nuln Oil');
    final citadel = await _paint(db, 'Citadel', 'Nuln Oil');
    Future<int?> paintOf(int id) async => (await (db.select(
      db.paletteSwatches,
    )..where((s) => s.id.equals(id))).getSingle()).manualPaintId;
    for (final maker in ['Games Workshop', 'Citadel', 'Warhammer']) {
      expect(await paintOf(swatches[maker]!), citadel.id, reason: maker);
    }
    // Another maker: the first paint of that code.
    expect(await paintOf(swatches['Tamiya']!), vallejo.id);
  });
}
