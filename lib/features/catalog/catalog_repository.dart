import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';

/// A catalogue paint with its brand, and what Eric owns of it (if any).
class CatalogEntry {
  const CatalogEntry({required this.paint, required this.brand, this.stock});

  final Paint paint;
  final Brand brand;
  final StockItem? stock;

  /// "Vallejo 70.950".
  String get label => '${brand.name} ${paint.code}';

  bool matches(String query) =>
      matchesSearch(query, [brand.name, paint.range, paint.code, paint.name]);
}

/// Thrown when adding a paint whose brand, range and code already exist.
class DuplicatePaintException implements Exception {
  const DuplicatePaintException(this.existing);

  final Paint existing;
}

/// Thrown when deleting a paint that a kit's palette uses.
class PaintInUseException implements Exception {
  const PaintInUseException();
}

/// Reads and writes the paint catalogue (brands and paints).
class CatalogRepository {
  const CatalogRepository(this._db);

  final AppDatabase _db;

  /// Brands in insertion order: the priority brands come first.
  Stream<List<Brand>> watchBrands() {
    return (_db.select(
      _db.brands,
    )..orderBy([(b) => OrderingTerm.asc(b.id)])).watch();
  }

  /// All paints, by brand then range then code.
  Stream<List<CatalogEntry>> watchCatalog() {
    final query = _db.select(_db.paints).join([
      innerJoin(_db.brands, _db.brands.id.equalsExp(_db.paints.brandId)),
      leftOuterJoin(
        _db.stockItems,
        _db.stockItems.paintId.equalsExp(_db.paints.id),
      ),
    ]);
    return query.watch().map((rows) {
      final entries = [
        for (final row in rows)
          CatalogEntry(
            paint: row.readTable(_db.paints),
            brand: row.readTable(_db.brands),
            stock: row.readTableOrNull(_db.stockItems),
          ),
      ];
      entries.sort(compareEntries);
      return entries;
    });
  }

  /// Adds a brand, or returns the existing one with the same name (ignoring
  /// case).
  Future<int> addBrand(String name) async {
    final trimmed = name.trim();
    final existing = await (_db.select(
      _db.brands,
    )..where((b) => b.name.lower().equals(trimmed.toLowerCase()))).get();
    if (existing.isNotEmpty) return existing.first.id;
    return _db.into(_db.brands).insert(BrandsCompanion.insert(name: trimmed));
  }

  /// Adds a paint Eric could not find in the catalogue.
  ///
  /// The code is stored in upper case ("xf-62" becomes "XF-62"), and the
  /// range reuses the existing spelling of the brand's range when it only
  /// differs by case. Throws [DuplicatePaintException] when the reference
  /// already exists.
  Future<int> addPaint({
    required int brandId,
    required String range,
    required String code,
    required String name,
    required int color,
  }) {
    return _db.transaction(() async {
      final companion = await _validated(
        brandId: brandId,
        range: range,
        code: code,
        name: name,
        color: color,
      );
      return _db.into(_db.paints).insert(companion);
    });
  }

  /// Corrects a catalogue reference, with the same rules as [addPaint].
  /// Stock lines and kits using it follow automatically.
  Future<void> updatePaint({
    required int id,
    required int brandId,
    required String range,
    required String code,
    required String name,
    required int color,
  }) {
    return _db.transaction(() async {
      final companion = await _validated(
        brandId: brandId,
        range: range,
        code: code,
        name: name,
        color: color,
        exceptId: id,
      );
      await (_db.update(
        _db.paints,
      )..where((p) => p.id.equals(id))).write(companion);
    });
  }

  /// Deletes a catalogue reference, with its stock line, shopping lines and
  /// matches.
  ///
  /// Throws [PaintInUseException] when a kit's palette uses it.
  Future<void> deletePaint(int id) {
    return _db.transaction(() async {
      final swatches = await (_db.select(
        _db.paletteSwatches,
      )..where((s) => s.paintId.equals(id))).get();
      if (swatches.isNotEmpty) throw const PaintInUseException();
      await (_db.delete(
        _db.shoppingItems,
      )..where((s) => s.paintId.equals(id))).go();
      await (_db.delete(
        _db.stockItems,
      )..where((s) => s.paintId.equals(id))).go();
      // Matches are removed by the database (ON DELETE CASCADE).
      await (_db.delete(_db.paints)..where((p) => p.id.equals(id))).go();
    });
  }

  /// Normalises a paint's fields and checks it is not a duplicate of another
  /// paint than [exceptId].
  Future<PaintsCompanion> _validated({
    required int brandId,
    required String range,
    required String code,
    required String name,
    required int color,
    int? exceptId,
  }) async {
    final normalizedCode = normalizePaintCode(code);
    final sameRange =
        await (_db.select(_db.paints)
              ..where(
                (p) =>
                    p.brandId.equals(brandId) &
                    p.range.lower().equals(range.trim().toLowerCase()) &
                    p.id.equals(exceptId ?? -1).not(),
              )
              ..limit(1))
            .getSingleOrNull();
    final rangeName = sameRange?.range ?? range.trim();

    final existing =
        await (_db.select(_db.paints)
              ..where(
                (p) =>
                    p.brandId.equals(brandId) &
                    p.range.equals(rangeName) &
                    p.code.upper().equals(normalizedCode) &
                    p.id.equals(exceptId ?? -1).not(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) throw DuplicatePaintException(existing);

    return PaintsCompanion.insert(
      brandId: brandId,
      range: rangeName,
      code: normalizedCode,
      name: name.trim(),
      color: color,
    );
  }
}

/// Paint codes are stored in upper case so typing "xf-62" or "XF-62" makes
/// no difference.
String normalizePaintCode(String code) => code.trim().toUpperCase();

/// Order used everywhere paints are listed: brand, range, then code.
int compareEntries(CatalogEntry a, CatalogEntry b) {
  final byBrand = a.brand.id.compareTo(b.brand.id);
  if (byBrand != 0) return byBrand;
  final byRange = a.paint.range.compareTo(b.paint.range);
  if (byRange != 0) return byRange;
  return naturalCompare(a.paint.code, b.paint.code);
}

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(databaseProvider)),
);

final brandsProvider = StreamProvider<List<Brand>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchBrands(),
);

final catalogProvider = StreamProvider<List<CatalogEntry>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchCatalog(),
);
