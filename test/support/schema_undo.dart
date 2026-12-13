import 'package:scaleshade/core/database/app_database.dart';

/// Back to version 31: no decals (brick 10), no marking steps, no
/// consumable kinds. Every test rewinding to an older version starts here.
Future<void> undoVersion32(AppDatabase db) async {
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
