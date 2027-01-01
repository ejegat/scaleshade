import 'package:scaleshade/core/database/app_database.dart';

/// Back to version 39: no suggestion refused (lot 17c).
Future<void> undoVersion40(AppDatabase db) =>
    db.customStatement('DROP TABLE kept_paints_before');

/// Back to version 38: nothing to tick on a colour mark (lot 17b).
Future<void> undoVersion39(AppDatabase db) async {
  await undoVersion40(db);
  await db.customStatement('ALTER TABLE colour_marks DROP COLUMN is_painted');
}

/// Back to version 36: no notes per variant (brick 9b).
Future<void> undoVersion37(AppDatabase db) async {
  await undoVersion39(db);
  for (final statement in [
    'DROP TABLE variant_notes',
    'ALTER TABLE variant_placements DROP COLUMN original_colours',
    'ALTER TABLE variant_placements DROP COLUMN colour_count',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to version 35: no scheme variants (brick 9).
Future<void> undoVersion36(AppDatabase db) async {
  await undoVersion37(db);
  for (final statement in [
    'DROP TABLE decal_placement_hidden',
    'DROP TABLE variant_mark_targets',
    'DROP TABLE variant_placement_colours',
    'DROP TABLE variant_placements',
    'DROP TABLE variant_swatch_targets',
    'DROP TABLE variant_colours',
    'ALTER TABLE kits DROP COLUMN active_variant_id',
    'PRAGMA foreign_keys = OFF',
    'ALTER TABLE decal_sheets DROP COLUMN variant_id',
    'ALTER TABLE decal_placements DROP COLUMN variant_id',
    'DROP TABLE scheme_variants',
  ]) {
    await db.customStatement(statement);
  }
}

/// Back to version 34: a colour could be twice on a decal (lot 15).
Future<void> undoVersion35(AppDatabase db) async {
  await undoVersion36(db);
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
