import 'package:scaleshade/core/database/app_database.dart';

/// Back to version 34: a colour could be twice on a decal (lot 15).
Future<void> undoVersion35(AppDatabase db) async {
  for (final statement in [
    'ALTER TABLE decal_placement_colours RENAME TO old_colours',
    'CREATE TABLE decal_placement_colours ('
        'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'placement_id INTEGER NOT NULL REFERENCES decal_placements (id) '
        'ON DELETE CASCADE, '
        'swatch_id INTEGER NOT NULL REFERENCES palette_swatches (id) '
        'ON DELETE CASCADE)',
    'INSERT INTO decal_placement_colours SELECT * FROM old_colours',
    'DROP TABLE old_colours',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to version 33: no marking notice of a sheet, no sheet to buy
/// (brick 10d-2).
Future<void> undoVersion34(AppDatabase db) async {
  await undoVersion35(db);
  for (final statement in [
    'ALTER TABLE manual_pages DROP COLUMN decal_sheet_id',
    'ALTER TABLE purchase_marks DROP COLUMN decal_sheet_id',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to version 32: no palette colour added for a decal (brick 10c).
Future<void> undoVersion33(AppDatabase db) async {
  await undoVersion34(db);
  await db.customStatement(
    'ALTER TABLE palette_swatches DROP COLUMN added_for_decal',
  );
}

/// Back to version 31: no decals (brick 10), no marking steps, no
/// consumable kinds. Every test rewinding to an older version starts here.
Future<void> undoVersion32(AppDatabase db) async {
  await undoVersion33(db);
  for (final statement in [
    'DROP TABLE decal_placement_colours',
    'DROP TABLE decal_placements',
    'DROP TABLE decals',
    'DROP TABLE decal_sheets',
    'ALTER TABLE kits DROP COLUMN group_decal_sessions',
    'ALTER TABLE build_steps DROP COLUMN kind',
    'ALTER TABLE build_steps DROP COLUMN scheme',
    'ALTER TABLE stock_items DROP COLUMN consumable_kind',
  ]) {
    await db.customStatement(statement);
  }
}
