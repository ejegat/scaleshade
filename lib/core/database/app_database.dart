import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'enums.dart';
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
    ShoppingItems,
    KitBrands,
    Kits,
    ManualPages,
    BuildSteps,
    StepZones,
    Sprues,
    Parts,
    PaletteSwatches,
    Placements,
    PageReadings,
    ColourTableRows,
    PageMarkers,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database file in the app's private folder, or uses [executor]
  /// (an in-memory database in tests).
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'scaleshade'));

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
  @override
  int get schemaVersion => 19;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedStarterCatalog(this);
      await seedKitBrands(this);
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
        await m.createTable(sprues);
        await m.addColumn(kits, kits.spruePlanPageId);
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
        // Tables rebuilt (foreign keys are not enforced yet here).
        await m.alterTable(
          TableMigration(
            sprues,
            columnTransformer: {sprues.name: const CustomExpression('letter')},
            newColumns: [
              sprues.copies,
              sprues.pageId,
              sprues.left,
              sprues.top,
              sprues.width,
              sprues.height,
            ],
          ),
        );
        await m.alterTable(
          TableMigration(
            parts,
            columnTransformer: {
              parts.sprue: const CustomExpression("NULLIF(sprue, '')"),
            },
            newColumns: [parts.isUnused, parts.fromPlan],
          ),
        );
      }
      // Created with the table above when coming from before 13.
      if (from == 13) await m.addColumn(parts, parts.fromPlan);
      if (from < 15) {
        await m.alterTable(
          TableMigration(
            placements,
            newColumns: [placements.isProposed, placements.isUncertain],
          ),
        );
      }
      if (from < 16) {
        await m.createTable(pageMarkers);
        await m.addColumn(manualPages, manualPages.verifiedAt);
      }
      if (from < 17) {
        await m.addColumn(shoppingItems, shoppingItems.kitId);
        await m.addColumn(shoppingItems, shoppingItems.replacesPaintId);
      }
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
            newColumns: [
              stockItems.label,
              stockItems.closedCount,
              stockItems.openedCount,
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
            newColumns: [stockItems.closedCount, stockItems.openedCount],
          ),
        );
      }
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless asked to enforce them.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
