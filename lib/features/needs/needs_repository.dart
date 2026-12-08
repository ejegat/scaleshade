import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// The needs Eric adds to a kit by hand (brick 8.2): what the manual does
/// not give. The palette's needs are computed (`kitNeeds`).
class NeedsRepository {
  const NeedsRepository(this._db);

  final AppDatabase _db;

  /// The needs added to a kit, oldest first.
  Stream<List<KitExtraNeed>> watchExtraNeeds(int kitId) =>
      (_db.select(_db.kitExtraNeeds)
            ..where((n) => n.kitId.equals(kitId))
            ..orderBy([(n) => OrderingTerm.asc(n.id)]))
          .watch();

  /// A catalogue paint the kit needs besides its palette.
  Future<int> addPaint(int kitId, int paintId, {String? note}) => _db
      .into(_db.kitExtraNeeds)
      .insert(
        KitExtraNeedsCompanion.insert(
          kitId: kitId,
          paintId: Value(paintId),
          note: Value(_clean(note)),
        ),
      );

  /// A consumable the kit needs, by name.
  Future<int> addConsumable(int kitId, String label, {String? note}) => _db
      .into(_db.kitExtraNeeds)
      .insert(
        KitExtraNeedsCompanion.insert(
          kitId: kitId,
          label: Value(label.trim()),
          note: Value(_clean(note)),
        ),
      );

  Future<void> setNote(int needId, String? note) =>
      (_db.update(_db.kitExtraNeeds)..where((n) => n.id.equals(needId))).write(
        KitExtraNeedsCompanion(note: Value(_clean(note))),
      );

  Future<void> remove(int needId) =>
      (_db.delete(_db.kitExtraNeeds)..where((n) => n.id.equals(needId))).go();

  /// Puts back a need just removed (undo).
  Future<void> restore(KitExtraNeed need) =>
      _db.into(_db.kitExtraNeeds).insert(need.toCompanion(true));

  static String? _clean(String? text) {
    final t = text?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}

final needsRepositoryProvider = Provider<NeedsRepository>(
  (ref) => NeedsRepository(ref.watch(databaseProvider)),
);

final extraNeedsProvider = StreamProvider.family<List<KitExtraNeed>, int>(
  (ref, kitId) => ref.watch(needsRepositoryProvider).watchExtraNeeds(kitId),
);
