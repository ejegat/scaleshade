import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'catalog_import.dart';

/// Single database instance shared by the whole app.
///
/// Tests replace it with an in-memory database via `overrideWithValue`.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(null, loadBundledCatalog);
  ref.onDispose(db.close);
  return db;
});
