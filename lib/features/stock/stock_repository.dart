import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../catalog/catalog_repository.dart';

/// Reads and writes Eric's paint stock. Pots are counted per reference.
class StockRepository {
  const StockRepository(this._db);

  final AppDatabase _db;

  /// Stock lines with their paint and brand, in catalogue order. A line at
  /// 0 pot only shows for a usual colour (see [_dropIfEmpty]).
  Stream<List<CatalogEntry>> watchStock() {
    final query =
        _db.select(_db.stockItems).join([
          innerJoin(
            _db.paints,
            _db.paints.id.equalsExp(_db.stockItems.paintId),
          ),
          innerJoin(_db.brands, _db.brands.id.equalsExp(_db.paints.brandId)),
        ])..where(
          _db.stockItems.potCount.isBiggerThanValue(0) |
              _db.stockItems.isUsual.equals(true),
        );
    return query.watch().map((rows) {
      final entries = [
        for (final row in rows)
          CatalogEntry(
            paint: row.readTable(_db.paints),
            brand: row.readTable(_db.brands),
            stock: row.readTable(_db.stockItems),
          ),
      ];
      entries.sort(compareEntries);
      return entries;
    });
  }

  Future<StockItem?> _itemOf(int paintId) {
    return (_db.select(
      _db.stockItems,
    )..where((s) => s.paintId.equals(paintId))).getSingleOrNull();
  }

  /// Records new pots of a paint (screen 10), adding to what is already in
  /// stock. [isUsual] replaces the previous setting.
  Future<void> addPots({
    required int paintId,
    required int count,
    required int openCount,
    required bool isUsual,
  }) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null) {
        await _db
            .into(_db.stockItems)
            .insert(
              StockItemsCompanion.insert(
                paintId: paintId,
                potCount: Value(count),
                openCount: Value(openCount),
                isUsual: Value(isUsual),
              ),
            );
      } else {
        await _update(
          item.id,
          potCount: item.potCount + count,
          openCount: item.openCount + openCount,
          isUsual: isUsual,
        );
      }
    });
  }

  /// Declares that a new pot has been opened.
  ///
  /// Returns true when Eric should be asked "Racheter ?": it was the last new
  /// pot of a usual colour.
  Future<bool> openPot(int paintId) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null || item.openCount >= item.potCount) return false;
      final openCount = item.openCount + 1;
      await _update(item.id, openCount: openCount);
      return item.isUsual && openCount == item.potCount;
    });
  }

  /// Declares that a pot is used up: one pot less, an open one if any.
  ///
  /// Returns true when the line left the stock (last pot of a colour that is
  /// not usual). A usual colour stays at 0 pot, shown as "épuisé".
  Future<bool> finishPot(int paintId) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null || item.potCount == 0) return false;
      await _update(
        item.id,
        potCount: item.potCount - 1,
        openCount: max(0, item.openCount - 1),
      );
      return _dropIfEmpty(paintId);
    });
  }

  /// Removes the stock line of a colour that is not usual once it has no
  /// pot left. Returns true when removed. Must run inside a transaction.
  Future<bool> _dropIfEmpty(int paintId) async {
    final removed =
        await (_db.delete(_db.stockItems)..where(
              (s) =>
                  s.paintId.equals(paintId) &
                  s.potCount.equals(0) &
                  s.isUsual.equals(false),
            ))
            .go();
    return removed > 0;
  }

  /// Corrects a stock line by hand. [openCount] is capped to [potCount].
  ///
  /// Returns true when the line left the stock (0 pot, not usual).
  Future<bool> edit({
    required int paintId,
    required int potCount,
    required int openCount,
    required bool isUsual,
  }) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null) return false;
      await _update(
        item.id,
        potCount: potCount,
        openCount: min(openCount, potCount),
        isUsual: isUsual,
      );
      return _dropIfEmpty(paintId);
    });
  }

  /// Removes a paint from the stock (it stays in the catalogue).
  Future<void> remove(int paintId) {
    return (_db.delete(
      _db.stockItems,
    )..where((s) => s.paintId.equals(paintId))).go();
  }

  /// True when a kit in progress still needs this paint: one of its palette
  /// colours uses it (chosen, or called for by the manual) and is not
  /// painted everywhere yet.
  Future<bool> isNeededByKitInProgress(int paintId) async {
    final swatches =
        await (_db.select(_db.paletteSwatches).join([
              innerJoin(
                _db.kits,
                _db.kits.id.equalsExp(_db.paletteSwatches.kitId),
              ),
            ])..where(
              _db.kits.status.equalsValue(KitStatus.inProgress) &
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

  /// Adds a paint to the shopping list after a "Racheter ?" prompt, unless
  /// it is already on it.
  Future<void> addToShoppingList(int paintId) {
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.shoppingItems,
      )..where((s) => s.paintId.equals(paintId))).get();
      if (existing.isNotEmpty) return;
      await _db
          .into(_db.shoppingItems)
          .insert(
            ShoppingItemsCompanion.insert(
              paintId: paintId,
              origin: ShoppingOrigin.restock,
            ),
          );
    });
  }

  Future<void> _update(int id, {int? potCount, int? openCount, bool? isUsual}) {
    return (_db.update(_db.stockItems)..where((s) => s.id.equals(id))).write(
      StockItemsCompanion(
        potCount: Value.absentIfNull(potCount),
        openCount: Value.absentIfNull(openCount),
        isUsual: Value.absentIfNull(isUsual),
      ),
    );
  }
}

final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(ref.watch(databaseProvider)),
);

final stockProvider = StreamProvider<List<CatalogEntry>>(
  (ref) => ref.watch(stockRepositoryProvider).watchStock(),
);
