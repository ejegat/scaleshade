import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

/// Back to the stock of version 17: pots counted per paint (rebuilt, as a
/// column in a foreign key cannot be dropped; consumables go).
Future<void> _undo18(AppDatabase db) async {
  for (final statement in [
    'PRAGMA foreign_keys = OFF',
    'CREATE TABLE stock_items_v17 (id INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, paint_id INTEGER NOT NULL UNIQUE REFERENCES paints '
        '(id), pot_count INTEGER NOT NULL DEFAULT 0, open_count INTEGER NOT '
        'NULL DEFAULT 0, is_usual INTEGER NOT NULL DEFAULT 0)',
    'INSERT INTO stock_items_v17 (id, paint_id, pot_count, open_count, '
        'is_usual) SELECT id, paint_id, closed_count + opened_count, '
        'opened_count, 0 FROM stock_items WHERE paint_id IS NOT NULL',
    'DROP TABLE stock_items',
    'ALTER TABLE stock_items_v17 RENAME TO stock_items',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to the stock of version 18: one state per item, no count.
Future<void> _undo19(AppDatabase db) async {
  for (final statement in [
    'CREATE TABLE stock_items_v18 (id INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, paint_id INTEGER NULL UNIQUE REFERENCES paints (id), '
        'label TEXT NULL, state TEXT NOT NULL)',
    'DROP TABLE stock_items',
    'ALTER TABLE stock_items_v18 RENAME TO stock_items',
  ]) {
    await db.customStatement(statement);
  }
}

/// Takes away what version 17 added: the kit and the replaced paint of a
/// shopping line (a column in a foreign key cannot be dropped: rebuilt).
Future<void> _undo17(AppDatabase db) async {
  await _undo18(db);
  for (final statement in [
    'PRAGMA foreign_keys = OFF',
    'CREATE TABLE shopping_items_v16 (id INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, paint_id INTEGER NOT NULL REFERENCES paints (id), '
        'pot_count INTEGER NOT NULL DEFAULT 1, origin TEXT NOT NULL, '
        'created_at INTEGER NOT NULL DEFAULT '
        "(CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)))",
    'INSERT INTO shopping_items_v16 SELECT id, paint_id, pot_count, origin, '
        'created_at FROM shopping_items',
    'DROP TABLE shopping_items',
    'ALTER TABLE shopping_items_v16 RENAME TO shopping_items',
  ]) {
    await db.customStatement(statement);
  }
}

/// Takes away what versions 16 and 17 added: the markers table, the checked
/// date, then the shopping line columns.
Future<void> _undo16(AppDatabase db) async {
  await _undo17(db);
  await db.customStatement('DROP TABLE page_markers');
  await db.customStatement('ALTER TABLE manual_pages DROP COLUMN verified_at');
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('scaleshade_db'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('12 → 13: sprues get a name, parts may have no sprue', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Shelby',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.preparing,
    );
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
    final swatch = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: '31');
    final placements = PlacementRepository(db);
    for (final reference in ['B12', '26']) {
      await placements.addPlacement(
        kitId: kitId,
        stepId: stepId,
        pageId: pageId,
        swatchId: swatch,
        partReference: reference,
        x: 0.5,
        y: 0.5,
      );
    }

    // Back to the tables of version 12.
    await _undo16(db);
    await db.customStatement('PRAGMA foreign_keys = OFF');
    for (final statement in [
      'DROP TABLE sprues',
      'CREATE TABLE sprues (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
          'kit_id INTEGER NOT NULL REFERENCES kits (id) ON DELETE CASCADE, '
          'letter TEXT NOT NULL, part_count INTEGER NOT NULL, '
          'UNIQUE (kit_id, letter))',
      "INSERT INTO sprues (kit_id, letter, part_count) VALUES ($kitId, 'B', 14)",
      'CREATE TABLE parts_v12 (id INTEGER NOT NULL PRIMARY KEY '
          'AUTOINCREMENT, kit_id INTEGER NOT NULL REFERENCES kits (id) '
          'ON DELETE CASCADE, reference TEXT NOT NULL, sprue TEXT NOT NULL, '
          'UNIQUE (kit_id, reference))',
      "INSERT INTO parts_v12 SELECT id, kit_id, reference, IFNULL(sprue, '') "
          'FROM parts',
      'DROP TABLE parts',
      'ALTER TABLE parts_v12 RENAME TO parts',
      'PRAGMA user_version = 12',
    ]) {
      await db.customStatement(statement);
    }
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final sprue = await db.select(db.sprues).getSingle();
    expect((sprue.name, sprue.partCount, sprue.copies), ('B', 14, 1));
    expect(sprue.pageId, isNull);
    final parts = {
      for (final p in await db.select(db.parts).get()) p.reference: p,
    };
    expect(parts['B12']!.sprue, 'B');
    expect(parts['26']!.sprue, isNull);
    expect(parts.values.any((p) => p.isUnused), isFalse);
    // The colours placed on the parts are still there.
    expect(await db.select(db.placements).get(), hasLength(2));
    await db.close();
  });

  test('13 → 14: parts get "from the plan"', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Shelby',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    await db
        .into(db.parts)
        .insert(PartsCompanion.insert(kitId: kitId, reference: '26'));
    await _undo16(db);
    await db.customStatement('ALTER TABLE parts DROP COLUMN from_plan');
    await db.customStatement('PRAGMA user_version = 13');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final part = await db.select(db.parts).getSingle();
    expect((part.reference, part.fromPlan), ('26', false));
    await db.close();
  });

  test('14 → 15: placements may be proposed, and have no part', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Shelby',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.preparing,
    );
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
    final swatch = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: '31');
    await PlacementRepository(db).addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      swatchId: swatch,
      partReference: '26',
      x: 0.5,
      y: 0.5,
    );

    // Back to the placements of version 14.
    await _undo16(db);
    await db.customStatement('PRAGMA foreign_keys = OFF');
    for (final statement in [
      'CREATE TABLE placements_v14 (id INTEGER NOT NULL PRIMARY KEY '
          'AUTOINCREMENT, step_id INTEGER NOT NULL REFERENCES build_steps '
          '(id) ON DELETE CASCADE, part_id INTEGER NOT NULL REFERENCES parts '
          '(id) ON DELETE CASCADE, swatch_id INTEGER NOT NULL REFERENCES '
          'palette_swatches (id) ON DELETE CASCADE, page_id INTEGER NOT NULL '
          'REFERENCES manual_pages (id) ON DELETE CASCADE, x REAL NOT NULL, '
          'y REAL NOT NULL, is_painted INTEGER NOT NULL DEFAULT 0)',
      'INSERT INTO placements_v14 SELECT id, step_id, part_id, swatch_id, '
          'page_id, x, y, is_painted FROM placements',
      'DROP TABLE placements',
      'ALTER TABLE placements_v14 RENAME TO placements',
      'PRAGMA user_version = 14',
    ]) {
      await db.customStatement(statement);
    }
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final placed = (await PlacementRepository(
      db,
    ).watchPlacements(kitId).first).single;
    expect((placed.partLabel, placed.isProposed), ('26', false));
    // A colour with no part can now be placed.
    await PlacementRepository(db).addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      swatchId: swatch,
      partReference: null,
      x: 0.2,
      y: 0.2,
    );
    expect(await db.select(db.placements).get(), hasLength(2));
    await db.close();
  });

  test('15 → 16: page markers, pages may be checked', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: '24004',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );

    // Back to version 15: no markers table, no checked date.
    await _undo16(db);
    await db.customStatement('PRAGMA user_version = 15');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final page = await db.select(db.manualPages).getSingle();
    expect((page.pageNumber, page.verifiedAt), (1, null));
    await db
        .into(db.pageMarkers)
        .insert(
          PageMarkersCompanion.insert(
            pageId: page.id,
            kind: MarkerKind.colourMarker,
            left: 0.1,
            top: 0.1,
            width: 0.02,
            height: 0.01,
          ),
        );
    expect(await db.select(db.pageMarkers).get(), hasLength(1));
    await db.close();
  });

  test(
    '16 → 17: shopping lines get their kit and the paint replaced',
    () async {
      final file = File('${dir.path}/db.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      final paint = (await db.select(db.paints).get()).first;
      await db
          .into(db.shoppingItems)
          .insert(
            ShoppingItemsCompanion.insert(
              paintId: paint.id,
              origin: ShoppingOrigin.review,
            ),
          );
      await _undo17(db);
      await db.customStatement('PRAGMA user_version = 16');
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      final item = await db.select(db.shoppingItems).getSingle();
      expect(
        (item.paintId, item.kitId, item.replacesPaintId),
        (paint.id, null, null),
      );
      await db.close();
    },
  );

  test('17 → 19: pots counted as closed and opened', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final paints = await (db.select(db.paints)..limit(4)).get();
    await _undo18(db);
    // Version 17: 2 new pots; 2 pots, 1 open; 0 pot of a usual colour.
    for (final (i, pots, open, usual) in [
      (0, 2, 0, 0),
      (1, 2, 1, 0),
      (2, 0, 0, 1),
    ]) {
      await db.customStatement(
        'INSERT INTO stock_items (paint_id, pot_count, open_count, is_usual) '
        'VALUES (${paints[i].id}, $pots, $open, $usual)',
      );
    }
    await db.customStatement('PRAGMA user_version = 17');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final items = await db.select(db.stockItems).get();
    expect(
      [
        for (final i in items)
          (i.paintId, i.label, i.closedCount, i.openedCount),
      ],
      [
        (paints[0].id, null, 2, 0),
        (paints[1].id, null, 1, 1),
        (paints[2].id, null, 0, 0),
      ],
    );
    // A consumable can now be stored.
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            label: const Value('Vernis mat'),
            closedCount: const Value(1),
          ),
        );
    await db.close();
  });

  test('18 → 19: each state becomes one pot', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final paints = await (db.select(db.paints)..limit(3)).get();
    await _undo19(db);
    for (final (i, state) in [(0, 'closed'), (1, 'opened'), (2, 'empty')]) {
      await db.customStatement(
        'INSERT INTO stock_items (paint_id, state) '
        "VALUES (${paints[i].id}, '$state')",
      );
    }
    await db.customStatement(
      "INSERT INTO stock_items (label, state) VALUES ('Apprêt', 'closed')",
    );
    await db.customStatement('PRAGMA user_version = 18');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final items = await db.select(db.stockItems).get();
    expect(
      [
        for (final i in items)
          (i.paintId, i.label, i.closedCount, i.openedCount),
      ],
      [
        (paints[0].id, null, 1, 0),
        (paints[1].id, null, 0, 1),
        (paints[2].id, null, 0, 0),
        (null, 'Apprêt', 1, 0),
      ],
    );
    await db.close();
  });
}
