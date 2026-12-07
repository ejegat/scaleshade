import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/database/parts_upkeep.dart';
import '../../core/utils/text_search.dart';

export '../../core/database/parts_upkeep.dart' show isLetterSprue, partLabel;

/// Thrown when declaring a sprue name the kit already has.
class DuplicateSprueException implements Exception {
  const DuplicateSprueException();
}

/// Thrown when adding a part the kit already has.
class DuplicatePartException implements Exception {
  const DuplicatePartException(this.label);

  final String label;
}

/// Part reference as typed: upper case, no spaces ("b 12" → "B12").
String normalizePartReference(String reference) =>
    reference.replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// Sprue letters at the start of a part reference ("B12" → "B", "PE3" →
/// "PE"); empty when the reference does not start with letters.
String sprueOf(String reference) =>
    RegExp(r'^[A-Z]+').firstMatch(normalizePartReference(reference))?[0] ?? '';

/// Sprue name as stored: spaces tidied, a letter in upper case ("b" → "B");
/// a name ("Carrosserie") is kept as typed.
String normalizeSprueName(String name) {
  final tidy = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  return RegExp(r'^[A-Za-z]{1,2}$').hasMatch(tidy) ? tidy.toUpperCase() : tidy;
}

/// How a sprue is called on screen: "Grappe B", or its name.
String sprueTitle(String name) => isLetterSprue(name) ? 'Grappe $name' : name;

/// Orders part names the way they read: by sprue, then number.
int comparePartReferences(String a, String b) => naturalCompare(a, b);

/// Letter after the last declared one: A, B, C… Empty when there is none
/// left or the sprues have names rather than letters.
String nextSprueLetter(List<Sprue> sprues) {
  if (sprues.any((s) => !isLetterSprue(s.name))) return '';
  final singles = [
    for (final s in sprues)
      if (s.name.length == 1) s.name.codeUnitAt(0),
  ];
  if (singles.isEmpty) return 'A';
  final next = singles.reduce((a, b) => a > b ? a : b) + 1;
  return next <= 'Z'.codeUnitAt(0) ? String.fromCharCode(next) : '';
}

/// Declares a kit's sprues and parts (brick 7c): per sprue (A1 to A30
/// created with the sprue) or plain numbers (1 to N), chosen per kit.
class PartsRepository {
  const PartsRepository(this._db);

  final AppDatabase _db;

  /// The kit's sprues, in the order they were declared.
  Stream<List<Sprue>> watchSprues(int kitId) {
    return (_db.select(_db.sprues)
          ..where((s) => s.kitId.equals(kitId))
          ..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
        .watch();
  }

  /// The kit's parts, by name ("A1", "A2"… "B1").
  Stream<List<Part>> watchParts(int kitId) {
    return (_db.select(
      _db.parts,
    )..where((p) => p.kitId.equals(kitId))).watch().map(
      (list) =>
          list..sort((a, b) => comparePartReferences(a.reference, b.reference)),
    );
  }

  Future<Kit> _kit(int kitId) =>
      (_db.select(_db.kits)..where((k) => k.id.equals(kitId))).getSingle();

  Future<List<Sprue>> _sprues(int kitId) =>
      (_db.select(_db.sprues)..where((s) => s.kitId.equals(kitId))).get();

  /// Chooses how the kit's parts are numbered. Per sprue, every sprue gets
  /// its parts 1 to N.
  Future<void> setNumbering(int kitId, PartNumbering numbering) {
    return _db.transaction(() async {
      await (_db.update(_db.kits)..where((k) => k.id.equals(kitId))).write(
        KitsCompanion(partNumbering: Value(numbering)),
      );
      if (numbering == PartNumbering.bySprue) {
        for (final sprue in await _sprues(kitId)) {
          await fillSprueParts(_db, sprue);
        }
      }
      await relabelParts(_db, kitId);
    });
  }

  /// Declares a sprue; per sprue, its parts 1 to [partCount] are created.
  /// Throws [DuplicateSprueException] when its name is already declared.
  Future<int> addSprue(
    int kitId,
    String name,
    int partCount, {
    int copies = 1,
  }) {
    return _db.transaction(() async {
      final normalized = normalizeSprueName(name);
      final others = await _sprues(kitId);
      _checkName(others, normalized);
      final order = others.fold(
        -1,
        (m, s) => s.sortOrder > m ? s.sortOrder : m,
      );
      final id = await _db
          .into(_db.sprues)
          .insert(
            SpruesCompanion.insert(
              kitId: kitId,
              name: normalized,
              partCount: partCount,
              copies: Value(copies),
              sortOrder: Value(order + 1),
            ),
          );
      await _fill(kitId, id);
      return id;
    });
  }

  /// Corrects a sprue. Per sprue, missing parts up to [partCount] are
  /// created and parts beyond it go unless a colour is placed on them.
  Future<void> updateSprue(
    Sprue sprue,
    String name,
    int partCount, {
    int? copies,
  }) {
    return _db.transaction(() async {
      final normalized = normalizeSprueName(name);
      _checkName([
        for (final s in await _sprues(sprue.kitId))
          if (s.id != sprue.id) s,
      ], normalized);
      await (_db.update(_db.sprues)..where((s) => s.id.equals(sprue.id))).write(
        SpruesCompanion(
          name: Value(normalized),
          partCount: Value(partCount),
          copies: Value.absentIfNull(copies),
        ),
      );
      final kit = await _kit(sprue.kitId);
      if (kit.partNumbering == PartNumbering.bySprue) {
        final beyond =
            await (_db.select(_db.parts)..where(
                  (p) =>
                      p.sprueId.equals(sprue.id) &
                      p.number.isBiggerThanValue(partCount),
                ))
                .get();
        await _deleteUnplaced(beyond);
      }
      await _fill(sprue.kitId, sprue.id);
    });
  }

  /// Removes a sprue with its parts and the colours placed on them.
  Future<void> deleteSprue(Sprue sprue) {
    return _db.transaction(() async {
      await (_db.delete(_db.sprues)..where((s) => s.id.equals(sprue.id))).go();
      await relabelParts(_db, sprue.kitId);
    });
  }

  /// Plain numbers: the kit has parts 1 to [count]. Missing ones are
  /// created; parts beyond it with no sprue go unless a colour is placed
  /// on them.
  Future<void> setPlainCount(int kitId, int count) {
    return _db.transaction(() async {
      final parts = await (_db.select(
        _db.parts,
      )..where((p) => p.kitId.equals(kitId))).get();
      final have = {for (final p in parts) p.number};
      for (var n = 1; n <= count; n++) {
        if (have.contains(n)) continue;
        await _db
            .into(_db.parts)
            .insert(
              PartsCompanion.insert(
                kitId: kitId,
                number: n,
                reference: '#new$n',
              ),
            );
      }
      await _deleteUnplaced([
        for (final p in parts)
          if (p.sprueId == null && p.number > count) p,
      ]);
      await relabelParts(_db, kitId);
    });
  }

  /// Adds one part by hand (a part the count missed). Throws
  /// [DuplicatePartException] when the kit has it already.
  Future<int> addPart(int kitId, {int? sprueId, required int number}) {
    return _db.transaction(() async {
      final kit = await _kit(kitId);
      final sprues = {for (final s in await _sprues(kitId)) s.id: s.name};
      final label = partLabel(
        sprueName: sprues[sprueId],
        number: number,
        numbering: kit.partNumbering,
      );
      final existing =
          await (_db.select(_db.parts)..where(
                (p) => p.kitId.equals(kitId) & p.reference.equals(label),
              ))
              .getSingleOrNull();
      if (existing != null) throw DuplicatePartException(label);
      return _db
          .into(_db.parts)
          .insert(
            PartsCompanion.insert(
              kitId: kitId,
              sprueId: Value(sprueId),
              number: number,
              reference: label,
            ),
          );
    });
  }

  /// Removes a part and the colours placed on it.
  Future<void> deletePart(int partId) =>
      (_db.delete(_db.parts)..where((p) => p.id.equals(partId))).go();

  /// Marks a part not used in this version of the kit (or used again).
  Future<void> setUnused(int partId, bool unused) {
    return (_db.update(_db.parts)..where((p) => p.id.equals(partId))).write(
      PartsCompanion(isUnused: Value(unused)),
    );
  }

  /// How many colours are placed on these parts.
  Future<int> placementCount(Iterable<int> partIds) async {
    final rows = await (_db.select(_db.placementColours).join([
      innerJoin(
        _db.placements,
        _db.placements.id.equalsExp(_db.placementColours.placementId),
      ),
    ])..where(_db.placements.partId.isIn(partIds.toList()))).get();
    return rows.length;
  }

  /// How many colours are placed on the parts of a sprue.
  Future<int> placementCountOnSprue(int sprueId) async {
    final parts = await (_db.select(
      _db.parts,
    )..where((p) => p.sprueId.equals(sprueId))).get();
    return placementCount([for (final p in parts) p.id]);
  }

  /// Id of the kit's part named [reference] ("B12", "26"). A part not
  /// declared yet is created: on its letter sprue ("B", declared then with
  /// no part count when missing), or on the named sprue [sprueName].
  Future<int> ensurePart(int kitId, String reference, {String? sprueName}) {
    return _db.transaction(() async {
      final typed = normalizePartReference(reference);
      final existing =
          await (_db.select(_db.parts)..where(
                (p) => p.kitId.equals(kitId) & p.reference.equals(typed),
              ))
              .getSingleOrNull();
      if (existing != null) return existing.id;
      final letters = sprueOf(typed);
      final number = int.tryParse(typed.substring(letters.length)) ?? 0;
      final name = sprueName ?? (letters.isEmpty ? null : letters);
      // A plain-numbered kit may know this part under its number only.
      final kit = await _kit(kitId);
      final label = partLabel(
        sprueName: name,
        number: number,
        numbering: kit.partNumbering,
      );
      final same =
          await (_db.select(_db.parts)..where(
                (p) => p.kitId.equals(kitId) & p.reference.equals(label),
              ))
              .getSingleOrNull();
      if (same != null) return same.id;
      int? sprueId;
      if (name != null) {
        final sprues = await _sprues(kitId);
        sprueId = sprues.where((s) => s.name == name).firstOrNull?.id;
        sprueId ??= await _db
            .into(_db.sprues)
            .insert(
              SpruesCompanion.insert(
                kitId: kitId,
                name: name,
                partCount: 0,
                sortOrder: Value(
                  sprues.fold(-1, (m, s) => s.sortOrder > m ? s.sortOrder : m) +
                      1,
                ),
              ),
            );
      }
      return _db
          .into(_db.parts)
          .insert(
            PartsCompanion.insert(
              kitId: kitId,
              sprueId: Value(sprueId),
              number: number,
              reference: label,
            ),
          );
    });
  }

  Future<void> _fill(int kitId, int sprueId) async {
    final kit = await _kit(kitId);
    if (kit.partNumbering == PartNumbering.bySprue) {
      final sprue = await (_db.select(
        _db.sprues,
      )..where((s) => s.id.equals(sprueId))).getSingle();
      await fillSprueParts(_db, sprue);
    }
    await relabelParts(_db, kitId);
  }

  /// Deletes these parts except those placed at a step (with a colour or
  /// fitted unpainted).
  Future<void> _deleteUnplaced(List<Part> parts) async {
    for (final p in parts) {
      final placed = await (_db.select(
        _db.placements,
      )..where((pl) => pl.partId.equals(p.id))).get();
      if (placed.isEmpty) await deletePart(p.id);
    }
  }

  void _checkName(List<Sprue> others, String name) {
    // "Carrosserie" and "carrosserie" are the same sprue.
    if (others.any((s) => s.name.toLowerCase() == name.toLowerCase())) {
      throw const DuplicateSprueException();
    }
  }
}

final partsRepositoryProvider = Provider<PartsRepository>(
  (ref) => PartsRepository(ref.watch(databaseProvider)),
);

final spruesProvider = StreamProvider.family<List<Sprue>, int>(
  (ref, kitId) => ref.watch(partsRepositoryProvider).watchSprues(kitId),
);

/// The kit's parts, by name.
final partsProvider = StreamProvider.family<List<Part>, int>(
  (ref, kitId) => ref.watch(partsRepositoryProvider).watchParts(kitId),
);
