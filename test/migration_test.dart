import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

import 'support/schema_undo.dart';

/// Back to version 27: no own assembly order.
Future<void> _undo28(AppDatabase db) async {
  await undoVersion32(db);
  await db.customStatement(
    'ALTER TABLE build_steps DROP COLUMN mount_after_step_id',
  );
}

/// Back to version 26: no step references, no step starting apart.
Future<void> _undo27(AppDatabase db) async {
  await _undo28(db);
  await db.customStatement('DROP TABLE step_links');
  await db.customStatement(
    'ALTER TABLE build_steps DROP COLUMN starts_subassembly',
  );
}

/// Back to version 25: no "paint after" step on colours and marks.
Future<void> _undo26(AppDatabase db) async {
  await _undo27(db);
  await db.customStatement(
    'ALTER TABLE placement_colours DROP COLUMN paint_after_step_id',
  );
  await db.customStatement(
    'ALTER TABLE colour_marks DROP COLUMN paint_after_step_id',
  );
}

/// Back to the shopping lines of version 24: purchase marks go, shopping
/// lines come back.
Future<void> _undo25(AppDatabase db) async {
  await _undo26(db);
  for (final statement in [
    'DROP TABLE purchase_marks',
    'CREATE TABLE shopping_items (id INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, paint_id INTEGER NOT NULL REFERENCES paints (id), '
        'pot_count INTEGER NOT NULL DEFAULT 1, origin TEXT NOT NULL, '
        'created_at INTEGER NOT NULL DEFAULT '
        "(CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), kit_id INTEGER "
        'NULL REFERENCES kits (id) ON DELETE SET NULL, replaces_paint_id '
        'INTEGER NULL REFERENCES paints (id) ON DELETE SET NULL)',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to the placements of version 20: one colour per placement, maybe
/// without a part; no colour marks, no checked zones.
Future<void> _undo21(AppDatabase db) async {
  await _undo25(db);
  for (final statement in [
    'PRAGMA foreign_keys = OFF',
    'CREATE TABLE placements_v20 (id INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, step_id INTEGER NOT NULL REFERENCES build_steps (id) '
        'ON DELETE CASCADE, part_id INTEGER NULL REFERENCES parts (id) ON '
        'DELETE CASCADE, swatch_id INTEGER NOT NULL REFERENCES '
        'palette_swatches (id) ON DELETE CASCADE, page_id INTEGER NOT NULL '
        'REFERENCES manual_pages (id) ON DELETE CASCADE, x REAL NOT NULL, y '
        'REAL NOT NULL, is_painted INTEGER NOT NULL DEFAULT 0, is_proposed '
        'INTEGER NOT NULL DEFAULT 0, is_uncertain INTEGER NOT NULL DEFAULT 0)',
    'INSERT INTO placements_v20 (step_id, part_id, swatch_id, page_id, x, y, '
        'is_painted) SELECT p.step_id, p.part_id, c.swatch_id, p.page_id, '
        'p.x, p.y, c.is_painted FROM placements p JOIN placement_colours c ON '
        'c.placement_id = p.id',
    'DROP TABLE placement_colours',
    'DROP TABLE colour_marks',
    'DROP TABLE placements',
    'ALTER TABLE placements_v20 RENAME TO placements',
    'ALTER TABLE step_zones DROP COLUMN is_verified',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to the kits, sprues and parts of version 19: zones on the parts
/// plan, a part's sprue by name, parts from the plan (tables rebuilt).
Future<void> _undo20(AppDatabase db) async {
  await _undo21(db);
  for (final statement in [
    'PRAGMA foreign_keys = OFF',
    'CREATE TABLE kits_v19 ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL, "manufacturer" TEXT NOT NULL, "reference" TEXT '
        'NOT NULL, "scale" TEXT NOT NULL, "status" TEXT NOT NULL DEFAULT '
        "'notStarted', \"barcode\" TEXT NULL, \"photo_path\" TEXT NULL, "
        '"scheme" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT '
        "(CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "
        '"sprue_plan_page_id" INTEGER NULL REFERENCES manual_pages (id) ON '
        'DELETE SET NULL)',
    'INSERT INTO kits_v19 (id, name, manufacturer, reference, scale, status, '
        'barcode, photo_path, scheme, created_at) SELECT id, name, '
        'manufacturer, reference, scale, status, barcode, photo_path, scheme, '
        'created_at FROM kits',
    'DROP TABLE kits',
    'ALTER TABLE kits_v19 RENAME TO kits',
    'CREATE TABLE parts_v19 ("id" INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, "kit_id" INTEGER NOT NULL REFERENCES kits (id) ON '
        'DELETE CASCADE, "reference" TEXT NOT NULL, "sprue" TEXT NULL, '
        '"is_unused" INTEGER NOT NULL DEFAULT 0, "from_plan" INTEGER NOT NULL '
        'DEFAULT 0, UNIQUE ("kit_id", "reference"))',
    'INSERT INTO parts_v19 (id, kit_id, reference, sprue, is_unused) SELECT '
        'p.id, p.kit_id, p.reference, (SELECT s.name FROM sprues s WHERE '
        's.id = p.sprue_id), p.is_unused FROM parts p',
    'DROP TABLE parts',
    'ALTER TABLE parts_v19 RENAME TO parts',
    'CREATE TABLE sprues_v19 ("id" INTEGER NOT NULL PRIMARY KEY '
        'AUTOINCREMENT, "kit_id" INTEGER NOT NULL REFERENCES kits (id) ON '
        'DELETE CASCADE, "name" TEXT NOT NULL, "part_count" INTEGER NOT NULL, '
        '"copies" INTEGER NOT NULL DEFAULT 1, "page_id" INTEGER NULL '
        'REFERENCES manual_pages (id) ON DELETE SET NULL, "left" REAL NULL, '
        '"top" REAL NULL, "width" REAL NULL, "height" REAL NULL, UNIQUE '
        '("kit_id", "name"))',
    'INSERT INTO sprues_v19 (id, kit_id, name, part_count, copies) SELECT id, '
        'kit_id, name, part_count, copies FROM sprues',
    'DROP TABLE sprues',
    'ALTER TABLE sprues_v19 RENAME TO sprues',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to the stock of version 17: pots counted per paint (rebuilt, as a
/// column in a foreign key cannot be dropped; consumables go).
Future<void> _undo18(AppDatabase db) async {
  await _undo20(db);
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
  await _undo20(db);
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
    final parts = {
      for (final p in await db.select(db.parts).get()) p.reference: p,
    };
    // A Revell kit: plain numbers, B12 is 12 on sprue B.
    expect((parts['12']!.sprueId, parts['12']!.number), (sprue.id, 12));
    expect(parts['26']!.sprueId, isNull);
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
        .insert(
          PartsCompanion.insert(kitId: kitId, number: 26, reference: '26'),
        );
    await _undo16(db);
    await db.customStatement('ALTER TABLE parts DROP COLUMN from_plan');
    await db.customStatement('PRAGMA user_version = 13');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final part = await db.select(db.parts).getSingle();
    expect((part.reference, part.number), ('26', 26));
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
    expect(placed.partLabel, '26');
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

  test('19 → 20: parts declared, plan and proposals gone', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kits = KitRepository(db);
    final nunu = await kits.addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24001',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    final revell = await kits.addKit(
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
            kitId: nunu,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    await StepRepository(db)
        .addStep(nunu, pageId, (left: 0, top: 0, width: 1, height: 1));
    final stepId = (await db.select(db.buildSteps).getSingle()).id;
    final swatch = await PaletteRepository(db)
        .addSwatch(kitId: nunu, manualCode: '31');
    await _undo20(db);
    for (final statement in [
      "INSERT INTO sprues (kit_id, name, part_count, page_id, \"left\", "
          "\"top\", width, height) VALUES ($nunu, 'B', 3, $pageId, 0.1, 0.1, "
          '0.5, 0.5)',
      "INSERT INTO sprues (kit_id, name, part_count) VALUES ($revell, 'B', 20)",
      "INSERT INTO parts (kit_id, reference, sprue, from_plan) VALUES "
          "($nunu, 'B2', 'B', 1), ($nunu, 'B207', 'B', 0), "
          "($revell, 'B13', 'B', 1), ($revell, '3', NULL, 1)",
      'UPDATE kits SET sprue_plan_page_id = $pageId',
      'INSERT INTO placements (step_id, part_id, swatch_id, page_id, x, y, '
          'is_painted, is_proposed) SELECT $stepId, id, $swatch, $pageId, 0.5, '
          "0.5, reference = 'B2', reference = 'B207' FROM parts WHERE kit_id = "
          '$nunu',
      'PRAGMA user_version = 19',
    ]) {
      await db.customStatement(statement);
    }
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final byKit = <int, List<String>>{};
    for (final p in await db.select(db.parts).get()) {
      byKit.putIfAbsent(p.kitId, () => []).add(p.reference);
    }
    // Per sprue: B1 to B3 created, B207 kept.
    expect(byKit[nunu]!..sort(), ['B1', 'B2', 'B207', 'B3']);
    // Revell: plain numbers.
    expect(byKit[revell]!..sort(), ['13', '3']);
    final numbering = {
      for (final k in await db.select(db.kits).get()) k.id: k.partNumbering,
    };
    expect(numbering, {
      nunu: PartNumbering.bySprue,
      revell: PartNumbering.plain,
    });
    // The proposed placement on B207 is gone; the painted one on B2 stays.
    final placed = (await PlacementRepository(
      db,
    ).watchPlacements(nunu).first).single;
    expect((placed.partLabel, placed.isPainted), ('B2', true));
    final sprue = (await db.select(db.sprues).get()).first;
    expect((sprue.name, sprue.partCount, sprue.sortOrder), ('B', 3, 0));
    await db.close();
  });

  test(
    '20 → 21: colours of a part gathered, free colours become marks',
    () async {
      final file = File('${dir.path}/db.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      final kitId = await KitRepository(db).addKit(
        name: 'Audi R8',
        manufacturer: 'Nunu Model',
        reference: 'PN24001',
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
      final steps = StepRepository(db);
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: 0,
        width: 1,
        height: 1,
      ));
      final stepId = (await db.select(db.buildSteps).getSingle()).id;
      final palette = PaletteRepository(db);
      final black = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
      final grey = await palette.addSwatch(kitId: kitId, manualCode: 'XF-63');
      final parts = PartsRepository(db);
      final b2 = await parts.ensurePart(kitId, 'B2');
      final b3 = await parts.ensurePart(kitId, 'B3');
      await _undo21(db);
      for (final statement in [
        // B2 in black (painted) and grey, black twice (one painted only), B3
        // in grey, a free black colour.
        'INSERT INTO placements (step_id, part_id, swatch_id, page_id, x, y, '
            'is_painted) VALUES '
            '($stepId, $b2, $black, $pageId, 0.2, 0.3, 1), '
            '($stepId, $b2, $grey, $pageId, 0.25, 0.3, 0), '
            '($stepId, $b2, $black, $pageId, 0.3, 0.3, 0), '
            '($stepId, $b3, $grey, $pageId, 0.5, 0.5, 1), '
            '($stepId, NULL, $black, $pageId, 0.7, 0.005, 0)',
        'PRAGMA user_version = 20',
      ]) {
        await db.customStatement(statement);
      }
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      final placed = await PlacementRepository(db)
          .watchPlacedParts(kitId)
          .first;
      expect(
        {
          for (final p in placed)
            p.partLabel: {for (final c in p.colours) c.swatchId: c.isPainted},
        },
        {
          'B2': {black: false, grey: false},
          'B3': {grey: true},
        },
      );
      // The first placement of B2 is kept, with its point.
      final b2Placed = placed.firstWhere((p) => p.partLabel == 'B2');
      expect((b2Placed.placement.x, b2Placed.placement.y), (0.2, 0.3));
      final mark = (await PlacementRepository(
        db,
      ).watchColourMarks(kitId).first).single;
      expect(
        (mark.swatchId, mark.stepId, mark.pageId),
        (black, stepId, pageId),
      );
      expect(mark.left, closeTo(0.69, 1e-9));
      expect((mark.top, mark.width), (0, 0.02));
      expect((await db.select(db.stepZones).getSingle()).isVerified, isFalse);
      expect(b2Placed.placement.labelLeft, isNull);
      await db.close();
    },
  );

  test('21 → 24: boxes for placed references, needs added by hand', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24001',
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
    final placements = PlacementRepository(db);
    final partId = await PartsRepository(db).ensurePart(kitId, 'B2');
    final id = await placements.placePart(
      stepId: stepId,
      pageId: pageId,
      partId: partId,
      x: 0.2,
      y: 0.3,
    );
    for (final column in ['left', 'top', 'width', 'height']) {
      await db.customStatement(
        'ALTER TABLE placements DROP COLUMN label_$column',
      );
    }
    await _undo25(db);
    await db.customStatement('DROP TABLE placement_labels');
    await db.customStatement('DROP TABLE kit_extra_needs');
    await db.customStatement('PRAGMA user_version = 21');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final repo = PlacementRepository(db);
    var placement = (await db.select(db.placements).getSingle());
    expect((placement.id, placement.x, placement.labelLeft), (id, 0.2, null));
    await repo.setLabelBox(
      id,
      (left: 0.19, top: 0.29, width: 0.03, height: 0.02),
      x: 0.2,
      y: 0.3,
    );
    placement = await db.select(db.placements).getSingle();
    expect(placement.labelWidth, 0.03);
    // A box found for a point the part has left is not kept; moving clears.
    await repo.setLabelBox(id, null, x: 0.5, y: 0.5);
    expect((await db.select(db.placements).getSingle()).labelWidth, 0.03);
    await repo.movePlacement(id, 0.5, 0.5);
    expect((await db.select(db.placements).getSingle()).labelWidth, isNull);
    // Version 23: other prints of a placed part's reference.
    await db
        .into(db.placementLabels)
        .insert(
          PlacementLabelsCompanion.insert(placementId: id, x: 0.8, y: 0.3),
        );
    expect(await db.select(db.placementLabels).get(), hasLength(1));
    // Version 24: needs added by hand.
    await db
        .into(db.kitExtraNeeds)
        .insert(KitExtraNeedsCompanion.insert(kitId: kitId));
    expect(await db.select(db.kitExtraNeeds).get(), hasLength(1));
    await db.close();
  });

  test('24 → 25: shopping lines give way to purchase marks', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final paint = (await db.select(db.paints).get()).first;
    await _undo25(db);
    await db.customStatement(
      'INSERT INTO shopping_items (paint_id, origin) VALUES '
      "(${paint.id}, 'review')",
    );
    await db.customStatement('PRAGMA user_version = 24');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    expect(await db.select(db.purchaseMarks).get(), isEmpty);
    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name = 'shopping_items'",
        )
        .get();
    expect(tables, isEmpty);
    await db
        .into(db.purchaseMarks)
        .insert(PurchaseMarksCompanion.insert(paintId: Value(paint.id)));
    expect(await db.select(db.purchaseMarks).get(), hasLength(1));
    await db.close();
  });

  test('25 → 26: colours and marks painted before assembly', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Shelby GT 350 H',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 6,
            imagePath: 'p6.jpg',
          ),
        );
    await StepRepository(db)
        .addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final stepId = (await db.select(db.buildSteps).getSingle()).id;
    final black = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: '302');
    final repo = PlacementRepository(db);
    await repo.addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      partReference: '13',
      swatchId: black,
      x: 0.4,
      y: 0.4,
      painted: true,
    );
    await repo.addColourMark(
      stepId: stepId,
      pageId: pageId,
      swatchId: black,
      left: 0.1,
      top: 0.1,
      width: 0.02,
      height: 0.02,
    );
    await _undo26(db);
    await db.customStatement('PRAGMA user_version = 25');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final repo2 = PlacementRepository(db);
    final colour = (await repo2.watchPlacements(kitId).first).single;
    expect(colour.isPainted, isTrue);
    expect(colour.paintAfterStepId, isNull);
    final mark = (await repo2.watchColourMarks(kitId).first).single;
    expect(mark.paintAfterStepId, isNull);
    await repo2.setMarkPaintAfter(mark.id, stepId);
    expect(
      (await repo2.watchColourMarks(kitId).first).single.paintAfterStepId,
      stepId,
    );
    await db.close();
  });

  test(
    '26 → 27: step references, steps going on from the one before',
    () async {
      final file = File('${dir.path}/db.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      final kitId = await KitRepository(db).addKit(
        name: 'Shelby GT 350 H',
        manufacturer: 'Revell',
        reference: '07242',
        scale: '1/24',
        status: KitStatus.inProgress,
      );
      final pageId = await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: 6,
              imagePath: 'p6.jpg',
            ),
          );
      final steps = StepRepository(db);
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: 0,
        width: 0.5,
        height: 1,
      ));
      await steps.addStep(kitId, pageId, (
        left: 0.5,
        top: 0,
        width: 0.5,
        height: 1,
      ));
      final black = await PaletteRepository(db)
          .addSwatch(kitId: kitId, manualCode: '302');
      final first = (await steps.watchSteps(kitId).first).first.step;
      await PlacementRepository(db).addColourMark(
        stepId: first.id,
        pageId: pageId,
        swatchId: black,
        left: 0.1,
        top: 0.1,
        width: 0.02,
        height: 0.02,
      );
      await _undo27(db);
      await db.customStatement('PRAGMA user_version = 26');
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      final steps2 = StepRepository(db);
      final all = await steps2.watchSteps(kitId).first;
      expect([for (final s in all) s.step.number], [1, 2]);
      expect(all.every((s) => !s.step.startsSubassembly), isTrue);
      expect(await StepLinkRepository(db).watchLinks(kitId).first, isEmpty);
      expect(
        await PlacementRepository(db).watchColourMarks(kitId).first,
        hasLength(1),
      );
      // The new table works.
      await StepLinkRepository(db).addLink(
        stepId: all[1].step.id,
        fromStepId: all[0].step.id,
        pageId: pageId,
        box: (left: 0.6, top: 0.2, width: 0.04, height: 0.03),
      );
      expect(
        await StepLinkRepository(db).watchLinks(kitId).first,
        hasLength(1),
      );
      await db.close();
    },
  );

  test('27 → 28: sub-assemblies in the manual\'s order', () async {
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final kitId = await KitRepository(db).addKit(
      name: 'Audi R8 LMS GT3',
      manufacturer: 'Platz',
      reference: 'PN24001',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 3,
            imagePath: 'p3.jpg',
          ),
        );
    final steps = StepRepository(db);
    for (final left in [0.0, 0.5]) {
      await steps.addStep(kitId, pageId, (
        left: left,
        top: 0,
        width: 0.5,
        height: 1,
      ));
    }
    final second = (await steps.watchSteps(kitId).first)[1].step;
    await StepLinkRepository(db).setStartsSubassembly(second.id, true);
    await _undo28(db);
    await db.customStatement('PRAGMA user_version = 27');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final all = await StepRepository(db).watchSteps(kitId).first;
    expect([for (final s in all) s.step.number], [1, 2]);
    expect(all[1].step.startsSubassembly, isTrue);
    expect(all.every((s) => s.step.mountAfterStepId == null), isTrue);
    await db.close();
  });
}
