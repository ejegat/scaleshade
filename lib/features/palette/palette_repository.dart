import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// Reads and writes a kit's palette: its numbered colours (swatches) and
/// the decoration scheme chosen.
///
/// Swatch numbers always run 1, 2, 3… without gaps: deleting one renumbers
/// the others.
class PaletteRepository {
  const PaletteRepository(this._db);

  final AppDatabase _db;

  /// All swatches of the kit, every scheme, by number.
  Stream<List<PaletteSwatch>> watchSwatches(int kitId) {
    return (_db.select(_db.paletteSwatches)
          ..where((s) => s.kitId.equals(kitId))
          ..orderBy([(s) => OrderingTerm.asc(s.number)]))
        .watch();
  }

  /// Adds a colour at the end of the palette. [manualCode] is stored in
  /// upper case.
  Future<int> addSwatch({
    required int kitId,
    required String manualCode,
    int? manualPaintId,
    String? scheme,
  }) {
    return _db.transaction(() async {
      final max = _db.paletteSwatches.number.max();
      final last =
          await (_db.selectOnly(_db.paletteSwatches)
                ..addColumns([max])
                ..where(_db.paletteSwatches.kitId.equals(kitId)))
              .map((row) => row.read(max))
              .getSingle() ??
          0;
      return _db
          .into(_db.paletteSwatches)
          .insert(
            PaletteSwatchesCompanion.insert(
              kitId: kitId,
              number: last + 1,
              manualCode: manualCode.trim().toUpperCase(),
              manualPaintId: Value(manualPaintId),
              scheme: Value(scheme),
            ),
          );
    });
  }

  /// Corrects the manual's code or the scheme of a colour. A new manual
  /// paint drops Eric's previous choice: the proposal starts again.
  Future<void> updateSwatch(
    PaletteSwatch swatch, {
    required String manualCode,
    required int? manualPaintId,
    required String? scheme,
  }) {
    final paintChanged = manualPaintId != swatch.manualPaintId;
    return (_db.update(
      _db.paletteSwatches,
    )..where((s) => s.id.equals(swatch.id))).write(
      PaletteSwatchesCompanion(
        manualCode: Value(manualCode.trim().toUpperCase()),
        manualPaintId: Value(manualPaintId),
        scheme: Value(scheme),
        paintId: paintChanged ? const Value(null) : const Value.absent(),
      ),
    );
  }

  /// Sets the paint Eric chose for a colour, or null to follow the
  /// automatic proposal again.
  Future<void> choosePaint(int swatchId, int? paintId) {
    return (_db.update(_db.paletteSwatches)
          ..where((s) => s.id.equals(swatchId)))
        .write(PaletteSwatchesCompanion(paintId: Value(paintId)));
  }

  /// Deletes a colour and renumbers the following ones.
  Future<void> deleteSwatch(PaletteSwatch swatch) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.paletteSwatches,
      )..where((s) => s.id.equals(swatch.id))).go();
      final rest =
          await (_db.select(_db.paletteSwatches)
                ..where((s) => s.kitId.equals(swatch.kitId))
                ..orderBy([(s) => OrderingTerm.asc(s.number)]))
              .get();
      for (final (i, s) in rest.indexed) {
        if (s.number != i + 1) {
          await (_db.update(_db.paletteSwatches)
                ..where((t) => t.id.equals(s.id)))
              .write(PaletteSwatchesCompanion(number: Value(i + 1)));
        }
      }
    });
  }

  /// Chooses the kit's decoration scheme (A, B, C…).
  Future<void> setScheme(int kitId, String? scheme) {
    return (_db.update(_db.kits)..where((k) => k.id.equals(kitId))).write(
      KitsCompanion(scheme: Value(scheme)),
    );
  }

  /// Ids of the paints already on the shopping list.
  Stream<Set<int>> watchShoppingPaintIds() {
    return _db
        .select(_db.shoppingItems)
        .watch()
        .map((items) => {for (final i in items) i.paintId});
  }

  /// Adds the missing paints of a review to the shopping list, skipping the
  /// ones already on it. Returns how many lines were added.
  Future<int> addToShoppingList(Iterable<int> paintIds) {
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
                origin: ShoppingOrigin.review,
              ),
            );
        added++;
      }
      return added;
    });
  }
}

final paletteRepositoryProvider = Provider<PaletteRepository>(
  (ref) => PaletteRepository(ref.watch(databaseProvider)),
);

final swatchesProvider = StreamProvider.family<List<PaletteSwatch>, int>(
  (ref, kitId) => ref.watch(paletteRepositoryProvider).watchSwatches(kitId),
);

final shoppingPaintIdsProvider = StreamProvider<Set<int>>(
  (ref) => ref.watch(paletteRepositoryProvider).watchShoppingPaintIds(),
);
