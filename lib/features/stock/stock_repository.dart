import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';
import '../catalog/catalog_repository.dart';

export 'pot_state.dart';

/// A stock item: a catalogue paint ([paint]) or a consumable named by
/// `item.label`.
class StockLine {
  const StockLine(this.item, this.paint);

  final StockItem item;
  final CatalogEntry? paint;

  bool get isConsumable => paint == null;

  /// "Tamiya XF-1" or the consumable's name.
  String get label => paint?.label ?? item.label ?? '';

  bool matches(String query) =>
      paint?.matches(query) ?? matchesSearch(query, [item.label ?? '']);
}

/// Thrown when adding a consumable whose name is already in the stock.
class DuplicateConsumableException implements Exception {
  const DuplicateConsumableException(this.existing);

  final StockItem existing;
}

/// Reads and writes Eric's stock: one entry per paint or consumable, with
/// the state of its pot (closed, opened, empty). No pot count.
class StockRepository {
  const StockRepository(this._db);

  final AppDatabase _db;

  /// Every stock item: paints in catalogue order, then consumables by name.
  /// Empty pots stay.
  Stream<List<StockLine>> watchStock() {
    final query = _db.select(_db.stockItems).join([
      leftOuterJoin(
        _db.paints,
        _db.paints.id.equalsExp(_db.stockItems.paintId),
      ),
      leftOuterJoin(_db.brands, _db.brands.id.equalsExp(_db.paints.brandId)),
    ]);
    return query.watch().map((rows) {
      final lines = <StockLine>[];
      for (final row in rows) {
        final item = row.readTable(_db.stockItems);
        final paint = row.readTableOrNull(_db.paints);
        lines.add(
          StockLine(
            item,
            paint == null
                ? null
                : CatalogEntry(
                    paint: paint,
                    brand: row.readTable(_db.brands),
                    stock: item,
                  ),
          ),
        );
      }
      lines.sort((a, b) {
        if (a.paint != null && b.paint != null) {
          return compareEntries(a.paint!, b.paint!);
        }
        if (a.paint != null) return -1;
        if (b.paint != null) return 1;
        return naturalCompare(searchKey(a.label), searchKey(b.label));
      });
      return lines;
    });
  }

  Future<StockItem?> _itemOf(int paintId) => (_db.select(
    _db.stockItems,
  )..where((s) => s.paintId.equals(paintId))).getSingleOrNull();

  /// Puts a paint in the stock with this [state], or changes the state of
  /// its entry.
  Future<void> setPaintState(int paintId, PotState state) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null) {
        await _db
            .into(_db.stockItems)
            .insert(
              StockItemsCompanion.insert(paintId: Value(paintId), state: state),
            );
      } else {
        await setState(item.id, state);
      }
      if (state != PotState.empty) await _bought(paintId);
    });
  }

  /// Puts a consumable in the stock. Throws [DuplicateConsumableException]
  /// when one has the same name (case and accents ignored).
  Future<int> addConsumable(String label, PotState state) {
    final name = label.trim();
    return _db.transaction(() async {
      final key = searchKey(name);
      for (final item in await (_db.select(
        _db.stockItems,
      )..where((s) => s.label.isNotNull())).get()) {
        if (searchKey(item.label!) == key) {
          throw DuplicateConsumableException(item);
        }
      }
      return _db
          .into(_db.stockItems)
          .insert(StockItemsCompanion.insert(label: Value(name), state: state));
    });
  }

  /// Changes the state of a stock item's pot.
  Future<void> setState(int itemId, PotState state) {
    return _db.transaction(() async {
      await (_db.update(_db.stockItems)..where((s) => s.id.equals(itemId)))
          .write(StockItemsCompanion(state: Value(state)));
      final item = await (_db.select(
        _db.stockItems,
      )..where((s) => s.id.equals(itemId))).getSingleOrNull();
      if (state != PotState.empty && item?.paintId != null) {
        await _bought(item!.paintId!);
      }
    });
  }

  Future<void> renameConsumable(int itemId, String label) {
    return (_db.update(_db.stockItems)..where((s) => s.id.equals(itemId)))
        .write(StockItemsCompanion(label: Value(label.trim())));
  }

  /// Removes an item from the stock (a paint stays in the catalogue).
  Future<void> remove(int itemId) =>
      (_db.delete(_db.stockItems)..where((s) => s.id.equals(itemId))).go();

  /// Puts back an item just removed (undo).
  Future<void> restore(StockItem item) => _db.into(_db.stockItems).insert(item);

  /// A paint now in stock leaves the shopping list.
  Future<void> _bought(int paintId) => (_db.delete(
    _db.shoppingItems,
  )..where((s) => s.paintId.equals(paintId))).go();

  /// True when a kit being prepared or in progress still needs this paint:
  /// one of its palette colours uses it (chosen, or called for by the
  /// manual) and is not painted everywhere yet.
  Future<bool> isNeededByActiveKit(int paintId) async {
    final swatches =
        await (_db.select(_db.paletteSwatches).join([
              innerJoin(
                _db.kits,
                _db.kits.id.equalsExp(_db.paletteSwatches.kitId),
              ),
            ])..where(
              _db.kits.status.isInValues([
                    KitStatus.preparing,
                    KitStatus.inProgress,
                  ]) &
                  (_db.paletteSwatches.paintId.equals(paintId) |
                      _db.paletteSwatches.manualPaintId.equals(paintId)),
            ))
            .map((row) => row.readTable(_db.paletteSwatches))
            .get();
    for (final swatch in swatches) {
      final placements = await (_db.select(
        _db.placements,
      )..where((p) => p.swatchId.equals(swatch.id))).get();
      // A colour not placed yet will be needed too.
      if (placements.isEmpty || placements.any((p) => !p.isPainted)) {
        return true;
      }
    }
    return false;
  }
}

final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(ref.watch(databaseProvider)),
);

final stockProvider = StreamProvider<List<StockLine>>(
  (ref) => ref.watch(stockRepositoryProvider).watchStock(),
);
