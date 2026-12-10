import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';
import '../../core/utils/paint_name.dart';

/// A catalogue paint with its brand, and what Eric owns of it (if any).
class CatalogEntry {
  const CatalogEntry({required this.paint, required this.brand, this.stock});

  final Paint paint;
  final Brand brand;
  final StockItem? stock;

  /// "Vallejo 70.950".
  String get label => '${brand.name} ${paint.code}';

  /// The name shown after the code: empty when the code already is the
  /// name (Citadel, see `paintNameAfterCode`).
  String get shownName => paintNameAfterCode(paint.code, paint.name);

  /// "Vallejo 70.950 Black", "Citadel Nuln Oil".
  String get labelWithName => joinShown([label, shownName]);

  bool matches(String query) =>
      matchesSearch(query, [brand.name, paint.range, paint.code, paint.name]);
}

/// Thrown when adding a paint whose brand, range and code already exist.
class DuplicatePaintException implements Exception {
  const DuplicatePaintException(this.existing);

  final Paint existing;
}

/// Thrown when renaming a brand or range to a name already used.
class DuplicateNameException implements Exception {
  const DuplicateNameException();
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
    return _db.transaction(() => _deletePaints([id]));
  }

  /// Renames a brand. Throws [DuplicateNameException] when another brand
  /// already has this name (ignoring case).
  Future<void> renameBrand(int id, String name) {
    return _db.transaction(() async {
      final trimmed = name.trim();
      final clash =
          await (_db.select(_db.brands)..where(
                (b) =>
                    b.name.lower().equals(trimmed.toLowerCase()) &
                    b.id.equals(id).not(),
              ))
              .get();
      if (clash.isNotEmpty) throw const DuplicateNameException();
      await (_db.update(_db.brands)..where((b) => b.id.equals(id))).write(
        BrandsCompanion(name: Value(trimmed)),
      );
    });
  }

  /// Deletes a brand with all its paints, their stock and shopping lines.
  ///
  /// Throws [PaintInUseException] when a kit's palette uses one of them.
  Future<void> deleteBrand(int id) {
    return _db.transaction(() async {
      final paints = await (_db.select(
        _db.paints,
      )..where((p) => p.brandId.equals(id))).get();
      await _deletePaints([for (final p in paints) p.id]);
      await (_db.delete(_db.brands)..where((b) => b.id.equals(id))).go();
    });
  }

  /// Renames a range of a brand. Throws [DuplicateNameException] when the
  /// brand already has another range with this name (ignoring case).
  Future<void> renameRange(int brandId, String range, String newName) {
    return _db.transaction(() async {
      final trimmed = newName.trim();
      final clash =
          await (_db.select(_db.paints)
                ..where(
                  (p) =>
                      p.brandId.equals(brandId) &
                      p.range.lower().equals(trimmed.toLowerCase()) &
                      p.range.equals(range).not(),
                )
                ..limit(1))
              .get();
      if (clash.isNotEmpty) throw const DuplicateNameException();
      await (_db.update(_db.paints)
            ..where((p) => p.brandId.equals(brandId) & p.range.equals(range)))
          .write(PaintsCompanion(range: Value(trimmed)));
    });
  }

  /// Deletes all paints of a brand's range, with their stock and shopping
  /// lines.
  ///
  /// Throws [PaintInUseException] when a kit's palette uses one of them.
  Future<void> deleteRange(int brandId, String range) {
    return _db.transaction(() async {
      final paints = await (_db.select(
        _db.paints,
      )..where((p) => p.brandId.equals(brandId) & p.range.equals(range))).get();
      await _deletePaints([for (final p in paints) p.id]);
    });
  }

  /// Deletes paints with their stock and purchase marks. Must run inside a
  /// transaction.
  Future<void> _deletePaints(List<int> ids) async {
    if (ids.isEmpty) return;
    final swatches = await (_db.select(
      _db.paletteSwatches,
    )..where((s) => s.paintId.isIn(ids) | s.manualPaintId.isIn(ids))).get();
    if (swatches.isNotEmpty) throw const PaintInUseException();
    await (_db.delete(
      _db.purchaseMarks,
    )..where((m) => m.paintId.isIn(ids))).go();
    await (_db.delete(_db.stockItems)..where((s) => s.paintId.isIn(ids))).go();
    // Matches are removed by the database (ON DELETE CASCADE).
    await (_db.delete(_db.paints)..where((p) => p.id.isIn(ids))).go();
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
