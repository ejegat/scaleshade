import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'backup_manifest.dart';

/// Reads a database file on its own, outside the app's database: no
/// migration runs and its version is left as it is.
Future<T> readDatabaseFile<T>(
  File file,
  Future<T> Function(QueryExecutor db) read,
) async {
  final db = NativeDatabase(file, enableMigrations: false);
  try {
    await db.ensureOpen(const _PlainUser());
    return await read(db);
  } finally {
    await db.close();
  }
}

class _PlainUser implements QueryExecutorUser {
  const _PlainUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

/// An image named by the database: its path and its kit.
typedef CitedImage = ({String path, String kit});

/// Every image named by the database, each path once. The only two columns
/// that name a file are `Kits.photoPath` and `ManualPages.imagePath`.
const citedImagesSql =
    "SELECT photo_path AS path, name AS kit FROM kits WHERE photo_path <> '' "
    'UNION ALL '
    'SELECT p.image_path, k.name FROM manual_pages p '
    "JOIN kits k ON k.id = p.kit_id WHERE p.image_path <> ''";

const countsSql =
    'SELECT (SELECT COUNT(*) FROM kits) AS kits, '
    '(SELECT COUNT(*) FROM manual_pages) AS pages, '
    '(SELECT COALESCE(SUM(closed_count + opened_count), 0) '
    'FROM stock_items) AS pots';

List<CitedImage> citedImages(Iterable<Map<String, Object?>> rows) {
  final seen = <String>{};
  return [
    for (final row in rows)
      if (seen.add(row['path']! as String))
        (path: row['path']! as String, kit: row['kit']! as String),
  ];
}

BackupCounts backupCounts(Map<String, Object?> row) => (
  kits: row['kits']! as int,
  pages: row['pages']! as int,
  pots: row['pots']! as int,
);

Future<int> databaseVersion(QueryExecutor db) async =>
    (await db.runSelect('PRAGMA user_version', const [])).single.values.single!
        as int;

/// SQLite's own check of the whole file.
Future<bool> databaseIsSound(QueryExecutor db) async {
  final rows = await db.runSelect('PRAGMA integrity_check', const []);
  return rows.length == 1 && rows.single.values.single == 'ok';
}
