/// Names of a kit's parts (brick 7c): worked out from the sprue, the number
/// and the kit's numbering, stored in `Parts.reference` so every screen can
/// show and sort them. Used by the parts repository and the migrations.
library;

import 'package:drift/drift.dart';

import 'app_database.dart';

/// A sprue name that is a letter printed on the sprue ("B", "PE"): its
/// parts are named by the letter and a number ("B12").
bool isLetterSprue(String name) => RegExp(r'^[A-Z]{1,2}$').hasMatch(name);

/// The name of a part: "B28" (letter sprue), "Carrosserie 3" (named
/// sprue), "28" (plain numbering, or no sprue).
String partLabel({
  required String? sprueName,
  required int number,
  required PartNumbering numbering,
}) {
  if (numbering == PartNumbering.plain || sprueName == null) return '$number';
  return isLetterSprue(sprueName) ? '$sprueName$number' : '$sprueName $number';
}

/// Gives every part of the kit its name. Two parts that would get the same
/// name (plain numbering of parts declared per sprue) keep the per-sprue
/// name.
Future<void> relabelParts(AppDatabase db, int kitId) async {
  final kit = await (db.select(
    db.kits,
  )..where((k) => k.id.equals(kitId))).getSingle();
  final sprues = {
    for (final s in await (db.select(
      db.sprues,
    )..where((s) => s.kitId.equals(kitId))).get())
      s.id: s.name,
  };
  final parts =
      await (db.select(db.parts)
            ..where((p) => p.kitId.equals(kitId))
            ..orderBy([(p) => OrderingTerm.asc(p.id)]))
          .get();
  final wanted = <int, String>{};
  final taken = <String>{};
  for (final p in parts) {
    final sprue = sprues[p.sprueId];
    var label = partLabel(
      sprueName: sprue,
      number: p.number,
      numbering: kit.partNumbering,
    );
    if (taken.contains(label)) {
      label = partLabel(
        sprueName: sprue,
        number: p.number,
        numbering: PartNumbering.bySprue,
      );
    }
    if (taken.contains(label)) label = '$label (${p.id})';
    taken.add(label);
    wanted[p.id] = label;
  }
  final changed = [
    for (final p in parts)
      if (wanted[p.id] != p.reference) p,
  ];
  // Two passes, so two parts can swap names without a clash.
  for (final p in changed) {
    await (db.update(db.parts)..where((x) => x.id.equals(p.id))).write(
      PartsCompanion(reference: Value('#${p.id}')),
    );
  }
  for (final p in changed) {
    await (db.update(db.parts)..where((x) => x.id.equals(p.id))).write(
      PartsCompanion(reference: Value(wanted[p.id]!)),
    );
  }
}

/// Creates the parts 1 to `partCount` a sprue does not have yet. Used with
/// per-sprue numbering; parts beyond the count are kept.
Future<void> fillSprueParts(AppDatabase db, Sprue sprue) async {
  final have = {
    for (final p in await (db.select(
      db.parts,
    )..where((p) => p.sprueId.equals(sprue.id))).get())
      p.number,
  };
  for (var n = 1; n <= sprue.partCount; n++) {
    if (have.contains(n)) continue;
    await db
        .into(db.parts)
        .insert(
          PartsCompanion.insert(
            kitId: sprue.kitId,
            sprueId: Value(sprue.id),
            number: n,
            // Named for real by relabelParts.
            reference: '#new${sprue.id}.$n',
          ),
        );
  }
}
