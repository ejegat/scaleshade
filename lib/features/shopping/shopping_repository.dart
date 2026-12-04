import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Shopping list lines. The full list (sharing, "Je ne trouve pas") is
/// brick 8; this shows and removes what the palette and the stock added.
class ShoppingRepository {
  ShoppingRepository(this._db);

  final AppDatabase _db;

  /// All lines, oldest first.
  Stream<List<ShoppingItem>> watchItems() {
    return (_db.select(
      _db.shoppingItems,
    )..orderBy([(s) => OrderingTerm.asc(s.createdAt)])).watch();
  }

  Future<void> remove(int id) {
    return (_db.delete(_db.shoppingItems)..where((s) => s.id.equals(id))).go();
  }

  /// Puts back a line removed by mistake (undo).
  Future<void> restore(ShoppingItem item) {
    return _db.into(_db.shoppingItems).insert(item);
  }
}

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => ShoppingRepository(ref.watch(databaseProvider)),
);

final shoppingItemsProvider = StreamProvider<List<ShoppingItem>>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchItems(),
);
