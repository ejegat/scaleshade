import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';

/// Stores [values] in the reading of a page, keeping what is already there
/// under other keys (the step numbers read in brick 7a).
Future<void> savePageReading(
  AppDatabase db,
  int pageId,
  Map<String, Object?> values,
) {
  return db.transaction(() async {
    final old = await (db.select(
      db.pageReadings,
    )..where((r) => r.pageId.equals(pageId))).getSingleOrNull();
    final json = <String, Object?>{
      if (old != null) ...(jsonDecode(old.resultJson) as Map<String, dynamic>),
      ...values,
    };
    await (db.delete(
      db.pageReadings,
    )..where((r) => r.pageId.equals(pageId))).go();
    await db
        .into(db.pageReadings)
        .insert(
          PageReadingsCompanion.insert(
            pageId: pageId,
            resultJson: jsonEncode(json),
            readAt: Value(DateTime.now()),
          ),
        );
  });
}
