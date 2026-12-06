import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Shopping list lines (screen 11): added by a kit's review, a "Racheter ?"
/// or by hand. One line per paint; a line leaves the list when its paint
/// enters the stock (see `StockRepository.addPots`).
class ShoppingRepository {
  ShoppingRepository(this._db);

  final AppDatabase _db;

  /// All lines, oldest first.
  Stream<List<ShoppingItem>> watchItems() {
    return (_db.select(
      _db.shoppingItems,
    )..orderBy([(s) => OrderingTerm.asc(s.createdAt)])).watch();
  }

  /// Puts [paintIds] on the list, skipping the ones already on it. Returns
  /// how many lines were added.
  Future<int> addAll(
    Iterable<int> paintIds,
    ShoppingOrigin origin, {
    int? kitId,
  }) {
    return _db.transaction(() async {
      final existing = {
        for (final i in await _db.select(_db.shoppingItems).get()) i.paintId,
      };
      var added = 0;
      for (final id in paintIds.toSet().difference(existing)) {
        await _db
            .into(_db.shoppingItems)
            .insert(
              ShoppingItemsCompanion.insert(
                paintId: id,
                origin: origin,
                kitId: Value(kitId),
              ),
            );
        added++;
      }
      return added;
    });
  }

  /// A paint added by hand ("+ Ajouter"): one pot more when it is already
  /// on the list.
  Future<void> addByHand(int paintId) {
    return _db.transaction(() async {
      final existing = await _lineOf(paintId);
      if (existing != null) {
        await setPotCount(existing.id, existing.potCount + 1);
        return;
      }
      await _db
          .into(_db.shoppingItems)
          .insert(
            ShoppingItemsCompanion.insert(
              paintId: paintId,
              origin: ShoppingOrigin.manual,
            ),
          );
    });
  }

  Future<ShoppingItem?> _lineOf(int paintId) => (_db.select(
    _db.shoppingItems,
  )..where((s) => s.paintId.equals(paintId))).getSingleOrNull();

  Future<void> setPotCount(int id, int count) {
    return (_db.update(_db.shoppingItems)..where((s) => s.id.equals(id))).write(
      ShoppingItemsCompanion(potCount: Value(count.clamp(1, 99))),
    );
  }

  /// "Je ne trouve pas" → "Choisir": the line now asks for [paintId] and
  /// remembers the paint first asked for. When [paintId] is already on the
  /// list, the pots join that line.
  Future<void> replacePaint(ShoppingItem item, int paintId) {
    if (paintId == item.paintId) return Future.value();
    return _db.transaction(() async {
      final other = await _lineOf(paintId);
      if (other != null) {
        await setPotCount(other.id, other.potCount + item.potCount);
        await remove(item.id);
        return;
      }
      await (_db.update(
        _db.shoppingItems,
      )..where((s) => s.id.equals(item.id))).write(
        ShoppingItemsCompanion(
          paintId: Value(paintId),
          // The first request stays the one remembered.
          replacesPaintId: Value(item.replacesPaintId ?? item.paintId),
        ),
      );
    });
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
