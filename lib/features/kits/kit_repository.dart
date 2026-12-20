import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/plural.dart';
import '../stock/decal_sheets.dart';
import '../../core/utils/text_search.dart';

/// French labels of a kit's status.
extension KitStatusLabel on KitStatus {
  String get label => switch (this) {
    KitStatus.notStarted => 'Pas commencée',
    KitStatus.preparing => 'En préparation',
    KitStatus.inProgress => 'En cours',
    KitStatus.finished => 'Terminée',
  };

  /// Display order in the list: kits in progress first.
  int get sortOrder => switch (this) {
    KitStatus.inProgress => 0,
    KitStatus.preparing => 1,
    KitStatus.notStarted => 2,
    KitStatus.finished => 3,
  };
}

/// Thrown when adding or renaming a kit brand to a name already used.
class DuplicateKitBrandException implements Exception {
  const DuplicateKitBrandException();
}

/// Reads and writes Eric's kits.
class KitRepository {
  const KitRepository(this._db);

  final AppDatabase _db;

  /// All kits: in progress, then box stash, then finished; newest first.
  Stream<List<Kit>> watchKits() {
    // Dart's sort is not stable: compare every criterion explicitly.
    return _db
        .select(_db.kits)
        .watch()
        .map(
          (kits) => kits
            ..sort((a, b) {
              final byStatus = a.status.sortOrder.compareTo(b.status.sortOrder);
              if (byStatus != 0) return byStatus;
              final byDate = b.createdAt.compareTo(a.createdAt);
              return byDate != 0 ? byDate : b.id.compareTo(a.id);
            }),
        );
  }

  Future<int> addKit({
    required String name,
    required String manufacturer,
    required String reference,
    required String scale,
    required KitStatus status,
    String? photoPath,
  }) {
    return _db.transaction(() async {
      final kitId = await _db
          .into(_db.kits)
          .insert(
            KitsCompanion.insert(
              name: name.trim(),
              manufacturer: manufacturer.trim(),
              reference: reference.trim(),
              scale: scale.trim(),
              status: Value(status),
              photoPath: Value(photoPath),
            ),
          );
      // Every kit comes with the decal sheet of its box (brick 10).
      await _db
          .into(_db.decalSheets)
          .insert(
            DecalSheetsCompanion.insert(
              origin: DecalSheetOrigin.kit,
              kitId: Value(kitId),
            ),
          );
      return kitId;
    });
  }

  Future<void> updateKit(
    int id, {
    required String name,
    required String manufacturer,
    required String reference,
    required String scale,
    required KitStatus status,
    required String? photoPath,
  }) {
    return (_db.update(_db.kits)..where((k) => k.id.equals(id))).write(
      KitsCompanion(
        name: Value(name.trim()),
        manufacturer: Value(manufacturer.trim()),
        reference: Value(reference.trim()),
        scale: Value(scale.trim()),
        status: Value(status),
        photoPath: Value(photoPath),
      ),
    );
  }

  /// Deletes a kit with its pages, steps, parts and palette (cascade).
  /// The photo file is deleted by the caller.
  /// Changes the kit's progress (not started, in progress, finished).
  /// « Regrouper les décalques » (brick 10c-2): decal sessions of steps
  /// that follow each other make one.
  Future<void> setGroupDecalSessions(int id, bool group) {
    return (_db.update(_db.kits)..where((k) => k.id.equals(id))).write(
      KitsCompanion(groupDecalSessions: Value(group)),
    );
  }

  Future<void> setStatus(int id, KitStatus status) {
    return (_db.update(_db.kits)..where((k) => k.id.equals(id))).write(
      KitsCompanion(status: Value(status)),
    );
  }

  /// Deletes a kit; its aftermarket decal sheets go back to the stock.
  Future<void> deleteKit(int id) {
    return _db.transaction(() async {
      await DecalSheetRepository(_db).releaseSheetsOf(id);
      await (_db.delete(_db.kits)..where((k) => k.id.equals(id))).go();
    });
  }

  /// Kit brands in alphabetical order.
  Stream<List<KitBrand>> watchKitBrands() {
    return (_db.select(_db.kitBrands)
          ..orderBy([(b) => OrderingTerm.asc(b.name.collate(Collate.noCase))]))
        .watch();
  }

  /// Adds a kit brand and returns its name; if one exists with the same name
  /// (ignoring case), returns that one instead.
  Future<String> addKitBrand(String name) async {
    final trimmed = name.trim();
    final existing = await (_db.select(
      _db.kitBrands,
    )..where((b) => b.name.lower().equals(trimmed.toLowerCase()))).get();
    if (existing.isNotEmpty) return existing.first.name;
    await _db
        .into(_db.kitBrands)
        .insert(KitBrandsCompanion.insert(name: trimmed));
    return trimmed;
  }

  /// Renames a kit brand and the kits that use it. Throws
  /// [DuplicateKitBrandException] when another brand has this name.
  Future<void> renameKitBrand(KitBrand brand, String newName) {
    return _db.transaction(() async {
      final trimmed = newName.trim();
      final clash =
          await (_db.select(_db.kitBrands)..where(
                (b) =>
                    b.name.lower().equals(trimmed.toLowerCase()) &
                    b.id.equals(brand.id).not(),
              ))
              .get();
      if (clash.isNotEmpty) throw const DuplicateKitBrandException();
      await (_db.update(_db.kitBrands)..where((b) => b.id.equals(brand.id)))
          .write(KitBrandsCompanion(name: Value(trimmed)));
      await (_db.update(_db.kits)
            ..where((k) => k.manufacturer.equals(brand.name)))
          .write(KitsCompanion(manufacturer: Value(trimmed)));
    });
  }

  /// Deletes a kit brand; the kits that used it keep no manufacturer.
  Future<void> deleteKitBrand(KitBrand brand) {
    return _db.transaction(() async {
      await (_db.update(_db.kits)
            ..where((k) => k.manufacturer.equals(brand.name)))
          .write(const KitsCompanion(manufacturer: Value('')));
      await (_db.delete(
        _db.kitBrands,
      )..where((b) => b.id.equals(brand.id))).go();
    });
  }
}

/// Kits with the same reference as the one being typed, whatever their
/// manufacturer (a typo in the brand must not hide a duplicate).
/// [exceptId] is the kit being edited.
List<Kit> findDuplicates(
  List<Kit> kits, {
  required String reference,
  int? exceptId,
}) {
  final ref = searchKey(reference);
  if (ref.isEmpty) return const [];
  return [
    for (final kit in kits)
      if (kit.id != exceptId && searchKey(kit.reference) == ref) kit,
  ];
}

/// Alert shown on the kit form, e.g. "Cette référence est déjà dans votre
/// réserve (1 exemplaire)." When the duplicates have another
/// manufacturer than [manufacturer], it names them so Eric checks the brand.
String duplicateMessage(List<Kit> duplicates, {required String manufacturer}) {
  final brand = searchKey(manufacturer);
  final sameBrand = [
    for (final kit in duplicates)
      if (brand.isEmpty ||
          kit.manufacturer.isEmpty ||
          searchKey(kit.manufacturer) == brand)
        kit,
  ];
  if (sameBrand.isEmpty) {
    final others = [
      for (final kit in duplicates) '${kit.manufacturer} (${kit.name})',
    ];
    return 'Cette référence existe déjà chez ${others.join(', ')}. '
        'Vérifiez la marque.';
  }

  int count(KitStatus s) => sameBrand.where((k) => k.status == s).length;
  final stash = count(KitStatus.notStarted);
  final preparing = count(KitStatus.preparing);
  final inProgress = count(KitStatus.inProgress);
  final finished = count(KitStatus.finished);
  if (preparing == 0 && inProgress == 0 && finished == 0) {
    return 'Cette référence est déjà dans votre réserve '
        '(${plural(stash, 'exemplaire')}).';
  }
  final parts = [
    if (stash > 0) '$stash en réserve',
    if (preparing > 0) '$preparing en préparation',
    if (inProgress > 0) '$inProgress en cours',
    if (finished > 0) '$finished terminée${finished > 1 ? 's' : ''}',
  ];
  return 'Vous avez déjà cette maquette : ${parts.join(', ')}.';
}

final kitRepositoryProvider = Provider<KitRepository>(
  (ref) => KitRepository(ref.watch(databaseProvider)),
);

final kitsProvider = StreamProvider<List<Kit>>(
  (ref) => ref.watch(kitRepositoryProvider).watchKits(),
);

final kitBrandsProvider = StreamProvider<List<KitBrand>>(
  (ref) => ref.watch(kitRepositoryProvider).watchKitBrands(),
);
