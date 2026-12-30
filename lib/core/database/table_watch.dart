import 'package:drift/drift.dart';

/// Reads that take several queries, kept up to date.
extension TableWatch on DatabaseConnectionUser {
  /// Runs [read] now, then after every change of one of [tables], the first
  /// time included: no change is missed between the read and the watch.
  ///
  /// Drift shares one stream between watched queries of the same text
  /// without comparing their tables. The names of [tables] are therefore in
  /// the text: a bare `SELECT 1` would follow the tables of whoever came
  /// first.
  Stream<T> watchTables<T>(
    Set<TableInfo<Table, Object?>> tables,
    Future<T> Function() read,
  ) {
    final names = [for (final t in tables) t.actualTableName]..sort();
    return customSelect(
      "SELECT '${names.join(' ')}'",
      readsFrom: tables,
    ).watch().asyncMap((_) => read());
  }
}
