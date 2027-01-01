import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'catalog_import.dart';
import 'enums.dart';
import 'parts_upkeep.dart';
import 'starter_catalog.dart';
import 'tables.dart';

export 'enums.dart';

part 'app_database.g.dart';

/// The app's local SQLite database.
///
/// After changing a table, regenerate the code with
/// `dart run build_runner build` and bump [schemaVersion] with a migration.
@DriftDatabase(
  tables: [
    Brands,
    Paints,
    PaintMatches,
    StockItems,
    PurchaseMarks,
    KitBrands,
    Kits,
    ManualPages,
    BuildSteps,
    StepZones,
    StepLinks,
    Sprues,
    Parts,
    PaletteSwatches,
    Placements,
    PlacementColours,
    PlacementLabels,
    KitExtraNeeds,
    ColourMarks,
    PageReadings,
    ColourTableRows,
    PageMarkers,
    DecalSheets,
    Decals,
    DecalPlacements,
    DecalPlacementColours,
    SchemeVariants,
    VariantColours,
    VariantSwatchTargets,
    VariantPlacements,
    VariantPlacementColours,
    VariantMarkTargets,
    DecalPlacementHidden,
    VariantNotes,
    KeptPaintsBefore,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database file in the app's private folder, or uses [executor]
  /// (an in-memory database in tests).
  ///
  /// [catalogJson] reads the full paint catalogue imported at creation and
  /// at version 29 (the bundled asset in the app); without it, only the
  /// starter catalogue is seeded, which keeps tests small and fast.
  AppDatabase([QueryExecutor? executor, this.catalogJson])
    : super(executor ?? driftDatabase(name: 'scaleshade'));

  Future<void>? _closing;

  /// Every caller waits for the same closing: a restore moves the file only
  /// once the database has really let go of it.
  @override
  Future<void> close() => _closing ??= super.close();

  /// Source of the full paint catalogue, see [importCatalog].
  final Future<String> Function()? catalogJson;

  Future<void> _importFullCatalog() async {
    final source = catalogJson;
    if (source != null) await importCatalog(this, await source());
  }

  /// History:
  /// 1. Brick 0: tables of the V0 data model.
  /// 2. Brick 1: starter paint catalogue (data only, no table change).
  /// 3. Paint codes in upper case (data only).
  /// 4. Brick 2: box photo on kits.
  /// 5. Kit brands table, filled with a starter list and existing kits.
  /// 6. Brick 3: image size of manual pages.
  /// 7. Brick 5: paint called for by a swatch, scheme chosen for a kit.
  /// 8. Brick 6: sprues of a kit and the page of their plan.
  /// 9. Mr. Color (Mr. Hobby) added to the starter catalogue (data only).
  /// 10. Brick 7a: proposed step zones and page readings.
  /// 11. Brick 7b: colour table rows.
  /// 12. Printed label of a colour table row.
  /// 13. Sprues for every maker: free name, copies, zone on the parts plan;
  ///     a part's sprue may be unknown; unused parts.
  /// 14. Parts listed by the parts plan.
  /// 15. Placements proposed by the reading, possibly without a part.
  /// 16. Markers of the pages boxed for training; pages checked.
  /// 17. Kit and replaced paint of a shopping line.
  /// 18. One pot state per stock item, consumables.
  /// 19. Pots counted again: closed and opened.
  /// 20. Brick 7c: parts declared per sprue or plain numbers; sprue zones,
  ///     the parts plan and the reading's proposed placements go.
  /// 21. Brick 7d-1: a placement is a part at a step with several colours,
  ///     each painted or not; colour marks; checked step zones.
  /// 22. Brick 7e: box of a placed part's printed reference.
  /// 23. Other prints of a placed part's reference.
  /// 24. Brick 8.2: needs added by hand.
  /// 25. Brick 8.3: the shopping list is computed; shopping lines give way
  ///     to purchase marks (ordered, free articles).
  /// 26. Ergonomics lot 6: colours and marks painted after assembly.
  /// 27. Ergonomics lot 7: step references, steps starting a sub-assembly.
  /// 28. Ergonomics lot 8: own assembly order of the sub-assemblies.
  /// 29. Full paint catalogue (data only): Revell and the other ranges;
  ///     five starter names follow the makers' current charts.
  /// 30. Swatches without a paint linked to the full catalogue (data only).
  /// 31. Citadel added to the catalogue (data only), swatches linked again.
  /// 32. Brick 10: decal sheets, decals and their placements; marking steps;
  ///     consumable kinds; every kit gets its box sheet.
  /// 33. Brick 10c: palette colours added for a decal painted instead.
  /// 34. Brick 10d-2: marking notice pages and purchases of aftermarket
  ///     decal sheets.
  /// 35. Ergonomics lot 15: a colour once per decal painted instead.
  /// 36. Brick 9a: scheme variants.
  /// 37. Brick 9b: a variant's notes; the original's colours a touch-up was
  ///     made on.
  /// 38. Three Tamiya names of the catalogue ended with ".jpeg" (data only).
  /// 39. Ergonomics lot 17b: a colour mark is ticked painted.
  /// 40. Ergonomics lot 17c: suggestions to assemble first refused.
  @override
  int get schemaVersion => 40;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedStarterCatalog(this);
      await seedKitBrands(this);
      await _importFullCatalog();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await seedStarterCatalog(this);
      if (from < 3) {
        // OR IGNORE: skip a code that would clash with an existing one.
        await customStatement('UPDATE OR IGNORE paints SET code = UPPER(code)');
      }
      if (from < 4) await m.addColumn(kits, kits.photoPath);
      if (from < 5) {
        await m.createTable(kitBrands);
        await seedKitBrands(this);
      }
      if (from < 6) {
        await m.addColumn(manualPages, manualPages.imageWidth);
        await m.addColumn(manualPages, manualPages.imageHeight);
      }
      if (from < 7) {
        await m.addColumn(paletteSwatches, paletteSwatches.manualPaintId);
        await m.addColumn(kits, kits.scheme);
      }
      if (from < 8) {
        // Tables of version 8, in SQL: they changed since (see 13 and 20).
        await customStatement(
          'CREATE TABLE sprues (id INTEGER NOT NULL PRIMARY KEY '
          'AUTOINCREMENT, kit_id INTEGER NOT NULL REFERENCES kits (id) '
          'ON DELETE CASCADE, letter TEXT NOT NULL, part_count INTEGER NOT '
          'NULL, UNIQUE (kit_id, letter))',
        );
        await customStatement(
          'ALTER TABLE kits ADD COLUMN sprue_plan_page_id INTEGER NULL '
          'REFERENCES manual_pages (id) ON DELETE SET NULL',
        );
      }
      if (from < 9) await seedStarterCatalog(this, brands: {'Mr. Hobby'});
      if (from < 10) {
        await m.addColumn(stepZones, stepZones.isProposed);
        await m.createTable(pageReadings);
      }
      if (from < 11) {
        await m.createTable(colourTableRows);
      }
      if (from < 12) {
        // Created with its label above when coming from before 11.
        if (from == 11) {
          await m.addColumn(colourTableRows, colourTableRows.label);
        }
        // Rows read so far: Mr. Color "C28" is printed "28"; a written
        // code is printed as it is.
        await customStatement(
          "UPDATE colour_table_rows SET label = CASE "
          "WHEN code GLOB 'C[0-9]*' THEN substr(code, 2) ELSE code END",
        );
      }
      if (from < 13) {
        // Tables of version 13, in SQL (foreign keys are not enforced yet
        // here); version 20 reshapes them again.
        for (final statement in [
          'CREATE TABLE sprues_v13 (id INTEGER NOT NULL PRIMARY KEY '
              'AUTOINCREMENT, kit_id INTEGER NOT NULL REFERENCES kits (id) '
              'ON DELETE CASCADE, name TEXT NOT NULL, part_count INTEGER NOT '
              'NULL, copies INTEGER NOT NULL DEFAULT 1, page_id INTEGER NULL '
              'REFERENCES manual_pages (id) ON DELETE SET NULL, "left" REAL '
              'NULL, "top" REAL NULL, width REAL NULL, height REAL NULL, '
              'UNIQUE (kit_id, name))',
          'INSERT INTO sprues_v13 (id, kit_id, name, part_count) '
              'SELECT id, kit_id, letter, part_count FROM sprues',
          'DROP TABLE sprues',
          'ALTER TABLE sprues_v13 RENAME TO sprues',
          'CREATE TABLE parts_v13 (id INTEGER NOT NULL PRIMARY KEY '
              'AUTOINCREMENT, kit_id INTEGER NOT NULL REFERENCES kits (id) '
              'ON DELETE CASCADE, reference TEXT NOT NULL, sprue TEXT NULL, '
              'is_unused INTEGER NOT NULL DEFAULT 0, from_plan INTEGER NOT '
              'NULL DEFAULT 0, UNIQUE (kit_id, reference))',
          "INSERT INTO parts_v13 (id, kit_id, reference, sprue) SELECT id, "
              "kit_id, reference, NULLIF(sprue, '') FROM parts",
          'DROP TABLE parts',
          'ALTER TABLE parts_v13 RENAME TO parts',
        ]) {
          await customStatement(statement);
        }
      }
      // Created with the table above when coming from before 13.
      if (from == 13) {
        await customStatement(
          'ALTER TABLE parts ADD COLUMN from_plan INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (from < 15) {
        // Placements of version 15, in SQL: reshaped again in 21.
        for (final statement in [
          'CREATE TABLE placements_v15 (id INTEGER NOT NULL PRIMARY KEY '
              'AUTOINCREMENT, step_id INTEGER NOT NULL REFERENCES '
              'build_steps (id) ON DELETE CASCADE, part_id INTEGER NULL '
              'REFERENCES parts (id) ON DELETE CASCADE, swatch_id INTEGER NOT '
              'NULL REFERENCES palette_swatches (id) ON DELETE CASCADE, '
              'page_id INTEGER NOT NULL REFERENCES manual_pages (id) ON '
              'DELETE CASCADE, x REAL NOT NULL, y REAL NOT NULL, is_painted '
              'INTEGER NOT NULL DEFAULT 0, is_proposed INTEGER NOT NULL '
              'DEFAULT 0, is_uncertain INTEGER NOT NULL DEFAULT 0)',
          'INSERT INTO placements_v15 (id, step_id, part_id, swatch_id, '
              'page_id, x, y, is_painted) SELECT id, step_id, part_id, '
              'swatch_id, page_id, x, y, is_painted FROM placements',
          'DROP TABLE placements',
          'ALTER TABLE placements_v15 RENAME TO placements',
        ]) {
          await customStatement(statement);
        }
      }
      if (from < 16) {
        await m.createTable(pageMarkers);
        await m.addColumn(manualPages, manualPages.verifiedAt);
      }
      // 17 gave shopping lines their kit and the paint replaced: the table
      // goes at 25.
      if (from < 18) {
        // Pots counted as closed and opened (2026-12-06); usual colours go.
        await m.alterTable(
          TableMigration(
            stockItems,
            columnTransformer: {
              stockItems.closedCount: const CustomExpression<int>(
                'MAX(pot_count - open_count, 0)',
              ),
              stockItems.openedCount: const CustomExpression<int>(
                'MIN(open_count, pot_count)',
              ),
            },
            // The table is rebuilt as it is today: the columns of versions 32
            // and 36 too.
            newColumns: [
              stockItems.label,
              stockItems.closedCount,
              stockItems.openedCount,
              stockItems.consumableKind,
            ],
          ),
        );
      } else if (from < 19) {
        // Version 18 kept one state per item: back to counted pots.
        await m.alterTable(
          TableMigration(
            stockItems,
            columnTransformer: {
              stockItems.closedCount: const CustomExpression<int>(
                "CASE state WHEN 'closed' THEN 1 ELSE 0 END",
              ),
              stockItems.openedCount: const CustomExpression<int>(
                "CASE state WHEN 'opened' THEN 1 ELSE 0 END",
              ),
            },
            newColumns: [
              stockItems.closedCount,
              stockItems.openedCount,
              stockItems.consumableKind,
            ],
          ),
        );
      }
      if (from < 20) await _declaredParts(m);
      if (from < 21) {
        await _placedParts(m);
      } else if (from < 22) {
        await _labelBoxes(m);
      }
      if (from < 23) await m.createTable(placementLabels);
      if (from < 24) await m.createTable(kitExtraNeeds);
      if (from < 25) {
        await customStatement('DROP TABLE IF EXISTS shopping_items');
        await m.createTable(purchaseMarks);
      }
      // Ergonomics lot 6: when to paint. Created with the tables before 21.
      if (from >= 21 && from < 26) {
        await m.addColumn(placementColours, placementColours.paintAfterStepId);
        await m.addColumn(colourMarks, colourMarks.paintAfterStepId);
      }
      // Ergonomics lot 7: step references and sub-assemblies.
      if (from < 27) {
        await m.addColumn(buildSteps, buildSteps.startsSubassembly);
        await m.createTable(stepLinks);
      }
      // Ergonomics lot 8: own assembly order; empty keeps the manual's.
      if (from < 28) {
        await m.addColumn(buildSteps, buildSteps.mountAfterStepId);
      }
      if (from < 29) {
        // Eric's choice (2026-12-10): starter names as in the catalogue file.
        for (final (brand, range, code, name) in renamedStarterPaints) {
          await customStatement(
            'UPDATE paints SET name = ? WHERE range = ? AND code = ? AND '
            'brand_id = (SELECT id FROM brands WHERE name = ?)',
            [name, range, code, brand],
          );
        }
        // Every paint of the file comes in, starter ones deleted included
        // (Eric, 2026-12-10); existing paints are left as they are.
        await _importFullCatalog();
      }
      // Swatches typed before their code was in the catalogue (Revell kits,
      // Tamiya TS, more Mr. Color): Eric keeps his palettes (2026-12-10).
      if (from < 30) await linkSwatchesToCatalog(this);
      // Citadel (code = name, "Nuln Oil"): only adds the paints the base
      // lacks, then links the swatches typed with their names.
      if (from >= 29 && from < 31) {
        await _importFullCatalog();
        await linkSwatchesToCatalog(this);
      }
      // Brick 10: decals. Every kit gets the sheet of its box.
      if (from < 32) {
        // Kits rebuilt at 20 and stock at 18 or 19 have their column.
        if (from >= 20) await m.addColumn(kits, kits.groupDecalSessions);
        await m.addColumn(buildSteps, buildSteps.kind);
        await m.addColumn(buildSteps, buildSteps.scheme);
        if (from >= 19) {
          await m.addColumn(stockItems, stockItems.consumableKind);
        }
        await m.createTable(decalSheets);
        await m.createTable(decals);
        await m.createTable(decalPlacements);
        await m.createTable(decalPlacementColours);
        await customStatement(
          "INSERT INTO decal_sheets (origin, kit_id) SELECT 'kit', id FROM kits",
        );
      }
      if (from < 33) {
        await m.addColumn(paletteSwatches, paletteSwatches.addedForDecal);
      }
      if (from < 34) {
        await m.addColumn(manualPages, manualPages.decalSheetId);
        // Created with the table before 25.
        if (from >= 25) {
          await m.addColumn(purchaseMarks, purchaseMarks.decalSheetId);
        }
      }
      // Created with its unique key before 32.
      if (from >= 32 && from < 35) {
        await customStatement(
          'DELETE FROM decal_placement_colours WHERE id NOT IN '
          '(SELECT MIN(id) FROM decal_placement_colours '
          'GROUP BY placement_id, swatch_id)',
        );
        await m.alterTable(TableMigration(decalPlacementColours));
      }
      // Brick 9: scheme variants.
      if (from < 36) {
        await m.createTable(schemeVariants);
        await m.createTable(variantColours);
        await m.createTable(variantSwatchTargets);
        await m.createTable(variantPlacements);
        await m.createTable(variantPlacementColours);
        await m.createTable(variantMarkTargets);
        await m.createTable(decalPlacementHidden);
        // Kits rebuilt at 20 and decals made at 32 have their column.
        if (from >= 20) await m.addColumn(kits, kits.activeVariantId);
        if (from >= 32) {
          await m.addColumn(decalSheets, decalSheets.variantId);
          await m.addColumn(decalPlacements, decalPlacements.variantId);
        }
      }
      // Brick 9b: a variant's notes, and what a touch-up was made on.
      if (from < 37) {
        await m.createTable(variantNotes);
        if (from >= 36) {
          await m.addColumn(
            variantPlacements,
            variantPlacements.originalColours,
          );
          await m.addColumn(variantPlacements, variantPlacements.colourCount);
          await customStatement(
            'UPDATE variant_placements SET '
            "original_colours = COALESCE((SELECT GROUP_CONCAT(c.swatch_id) "
            'FROM placement_colours c '
            "WHERE c.placement_id = variant_placements.placement_id), ''), "
            'colour_count = (SELECT COUNT(*) FROM variant_placement_colours c '
            'WHERE c.variant_placement_id = variant_placements.id)',
          );
        }
      }
      if (from < 38) {
        await customStatement(
          'UPDATE paints SET name = SUBSTR(name, 1, LENGTH(name) - 5) '
          "WHERE name LIKE '%.jpeg'",
        );
      }
      // Lot 17b: a mark without a part is ticked painted. Marks made at 21
      // have their column.
      if (from < 39 && from >= 21) {
        await m.addColumn(colourMarks, colourMarks.isPainted);
      }
      // Lot 17c: suggestions to assemble first that were refused.
      if (from < 40) await m.createTable(keptPaintsBefore);
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless asked to enforce them.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Version 20 (brick 7c): parts declared per sprue or by plain numbers.
  /// Revell kits get plain numbers; sprue zones and the parts plan page go;
  /// each part gets its sprue and number; proposed placements are deleted;
  /// per-sprue kits get their sprues' parts 1 to N.
  Future<void> _declaredParts(Migrator m) async {
    await customStatement('DELETE FROM placements WHERE is_proposed = 1');
    await m.alterTable(
      TableMigration(
        kits,
        columnTransformer: {
          kits.partNumbering: const CustomExpression<String>(
            "CASE WHEN manufacturer LIKE 'revell%' THEN 'plain' "
            "ELSE 'bySprue' END",
          ),
        },
        // The table is rebuilt as it is today: the columns of versions 32
        // and 36 too.
        newColumns: [
          kits.partNumbering,
          kits.groupDecalSessions,
          kits.activeVariantId,
        ],
      ),
    );
    await m.alterTable(
      TableMigration(
        sprues,
        columnTransformer: {
          sprues.sortOrder: const CustomExpression<int>(
            '(SELECT COUNT(*) FROM sprues s2 WHERE s2.kit_id = '
            'sprues.kit_id AND s2.name < sprues.name)',
          ),
        },
        newColumns: [sprues.sortOrder],
      ),
    );
    await m.alterTable(
      TableMigration(
        parts,
        columnTransformer: {
          parts.sprueId: const CustomExpression<int>(
            '(SELECT s.id FROM sprues s WHERE s.kit_id = parts.kit_id AND '
            "s.name = COALESCE(parts.sprue, RTRIM(parts.reference, "
            "'0123456789')))",
          ),
          parts.number: const CustomExpression<int>(
            "CAST(LTRIM(reference, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ') AS INTEGER)",
          ),
        },
        newColumns: [parts.sprueId, parts.number],
      ),
    );
    for (final kit in await select(kits).get()) {
      if (kit.partNumbering == PartNumbering.bySprue) {
        for (final sprue in await (select(
          sprues,
        )..where((s) => s.kitId.equals(kit.id))).get()) {
          await fillSprueParts(this, sprue);
        }
      }
      await relabelParts(this, kit.id);
    }
  }

  /// Version 21 (brick 7d-1): one placement per part, step and page, with
  /// its colours. The colours of a part placed several times on a page join
  /// the first placement (a colour placed twice is painted when both were);
  /// a colour placed with no part becomes a colour mark at its point.
  Future<void> _placedParts(Migrator m) async {
    await m.createTable(placementColours);
    await m.createTable(colourMarks);
    await m.addColumn(stepZones, stepZones.isVerified);
    // A mark box of 2 % of the page around the point.
    const half = 0.01;
    for (final statement in [
      'INSERT INTO placement_colours (placement_id, swatch_id, is_painted) '
          'SELECT (SELECT MIN(q.id) FROM placements q WHERE q.step_id = '
          'p.step_id AND q.part_id = p.part_id AND q.page_id = p.page_id), '
          'p.swatch_id, MIN(p.is_painted) FROM placements p WHERE p.part_id '
          'IS NOT NULL GROUP BY p.step_id, p.part_id, p.page_id, p.swatch_id',
      'INSERT INTO colour_marks (step_id, page_id, swatch_id, "left", "top", '
          'width, height) SELECT step_id, page_id, swatch_id, MAX(x - $half, '
          '0), MAX(y - $half, 0), ${2 * half}, ${2 * half} FROM placements '
          'WHERE part_id IS NULL',
      'DELETE FROM placements WHERE part_id IS NULL OR id NOT IN (SELECT '
          'placement_id FROM placement_colours)',
    ]) {
      await customStatement(statement);
    }
    await m.alterTable(
      TableMigration(placements, newColumns: _labelBoxColumns),
    );
  }

  List<GeneratedColumn> get _labelBoxColumns => [
    placements.labelLeft,
    placements.labelTop,
    placements.labelWidth,
    placements.labelHeight,
  ];

  /// Version 22 (brick 7e): the box of a placed part's printed reference,
  /// found when the part is placed. Placements from before have none: their
  /// point was the colour's, not the reference's.
  Future<void> _labelBoxes(Migrator m) async {
    for (final column in _labelBoxColumns) {
      await m.addColumn(placements, column);
    }
  }
}
