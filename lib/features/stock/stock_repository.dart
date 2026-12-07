import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';
import '../catalog/catalog_repository.dart';

export 'pot_count.dart';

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

/// What "Pot ouvert" did.
enum OpenPotResult {
  /// A closed pot became an opened one.
  opened,

  /// No closed pot in the stock: an opened pot was added.
  added,
}

/// Reads and writes Eric's stock: one entry per paint or consumable, its
/// pots counted as closed and opened. An entry at 0 pot stays ("vide").
class StockRepository {
  const StockRepository(this._db);

  final AppDatabase _db;

  /// Every stock item: paints in catalogue order, then consumables by name.
  /// Entries at 0 pot stay.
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

  Future<StockItem?> _item(int itemId) => (_db.select(
    _db.stockItems,
  )..where((s) => s.id.equals(itemId))).getSingleOrNull();

  /// Stock entry of a paint, if any.
  Future<StockItem?> itemOfPaint(int paintId) => _itemOf(paintId);

  /// Adds pots of a paint: creates its entry or adds to its counts.
  Future<void> addPaintPots(int paintId, {int closed = 0, int opened = 0}) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null) {
        await _db
            .into(_db.stockItems)
            .insert(
              StockItemsCompanion.insert(
                paintId: Value(paintId),
                closedCount: Value(closed),
                openedCount: Value(opened),
              ),
            );
      } else {
        await _write(
          item,
          item.closedCount + closed,
          item.openedCount + opened,
        );
      }
      if (closed + opened > 0) await _bought(paintId);
    });
  }

  /// Puts a consumable in the stock with its pots. Throws
  /// [DuplicateConsumableException] when one has the same name (case and
  /// accents ignored).
  Future<int> addConsumable(String label, {int closed = 0, int opened = 0}) {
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
          .insert(
            StockItemsCompanion.insert(
              label: Value(name),
              closedCount: Value(closed),
              openedCount: Value(opened),
            ),
          );
    });
  }

  /// Sets the closed and opened pots of a stock item (never below 0).
  Future<void> setCounts(
    int itemId, {
    required int closed,
    required int opened,
  }) {
    return _db.transaction(() async {
      final item = await _item(itemId);
      if (item != null) await _write(item, closed, opened);
    });
  }

  Future<void> _write(StockItem item, int closed, int opened) async {
    final c = closed < 0 ? 0 : closed;
    final o = opened < 0 ? 0 : opened;
    await (_db.update(
      _db.stockItems,
    )..where((s) => s.id.equals(item.id))).write(
      StockItemsCompanion(closedCount: Value(c), openedCount: Value(o)),
    );
    if (c + o > 0 && item.paintId != null) await _bought(item.paintId!);
  }

  /// "Pot ouvert": a closed pot of this paint becomes an opened one. With no
  /// closed pot in the stock, an opened pot is added.
  Future<OpenPotResult> openPot(int paintId) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item != null && item.closedCount > 0) {
        await _write(item, item.closedCount - 1, item.openedCount + 1);
        return OpenPotResult.opened;
      }
      await addPaintPots(paintId, opened: 1);
      return OpenPotResult.added;
    });
  }

  /// "Pot terminé": one opened pot fewer (a closed one when none is opened).
  /// Returns the entry afterwards; null when there was no pot to finish.
  Future<StockItem?> finishPot(int paintId) {
    return _db.transaction(() async {
      final item = await _itemOf(paintId);
      if (item == null || item.closedCount + item.openedCount == 0) return null;
      if (item.openedCount > 0) {
        await _write(item, item.closedCount, item.openedCount - 1);
      } else {
        await _write(item, item.closedCount - 1, 0);
      }
      return _item(item.id);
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
        _db.placementColours,
      )..where((c) => c.swatchId.equals(swatch.id))).get();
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
