import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/plural.dart';
import '../../core/utils/text_search.dart';

/// French labels of a kit's status.
extension KitStatusLabel on KitStatus {
  String get label => switch (this) {
    KitStatus.notStarted => 'Pas commencée',
    KitStatus.inProgress => 'En cours',
    KitStatus.finished => 'Terminée',
  };

  /// Display order in the list: kits in progress first.
  int get sortOrder => switch (this) {
    KitStatus.inProgress => 0,
    KitStatus.notStarted => 1,
    KitStatus.finished => 2,
  };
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
    return _db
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
  Future<void> deleteKit(int id) {
    return (_db.delete(_db.kits)..where((k) => k.id.equals(id))).go();
  }
}

/// Kits with the same reference as the one being typed, and the same
/// manufacturer when both are known. [exceptId] is the kit being edited.
List<Kit> findDuplicates(
  List<Kit> kits, {
  required String manufacturer,
  required String reference,
  int? exceptId,
}) {
  final ref = searchKey(reference);
  if (ref.isEmpty) return const [];
  final brand = searchKey(manufacturer);
  return [
    for (final kit in kits)
      if (kit.id != exceptId &&
          searchKey(kit.reference) == ref &&
          (brand.isEmpty ||
              kit.manufacturer.isEmpty ||
              searchKey(kit.manufacturer) == brand))
        kit,
  ];
}

/// Alert shown on the kit form, e.g. "Cette référence est déjà dans votre
/// stock de boîtes (1 exemplaire)."
String duplicateMessage(List<Kit> duplicates) {
  int count(KitStatus s) => duplicates.where((k) => k.status == s).length;
  final stash = count(KitStatus.notStarted);
  final inProgress = count(KitStatus.inProgress);
  final finished = count(KitStatus.finished);
  if (inProgress == 0 && finished == 0) {
    return 'Cette référence est déjà dans votre stock de boîtes '
        '(${plural(stash, 'exemplaire')}).';
  }
  final parts = [
    if (stash > 0) '$stash dans le stock de boîtes',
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
