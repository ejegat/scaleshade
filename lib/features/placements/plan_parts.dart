/// The parts listed by the reading of the parts plan (preparation step
/// "Grappes"): read numbers checked by Eric, then turned into the kit's
/// parts, each with the sprue whose zone holds it.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../reading/part_code_reading.dart' show savePageReading;
import '../reading/parts_plan.dart';
import 'placement_repository.dart';

/// What the reading of the plan found, and whether Eric validated it.
class PlanReading {
  const PlanReading({
    required this.pageId,
    required this.numbers,
    required this.validated,
  });

  final int pageId;
  final List<PlanNumber> numbers;

  /// The parts were created from it.
  final bool validated;

  int get unused => numbers.where((n) => n.unused).length;
}

/// A part the plan gives: its reference ("26", or "B12" in a sprue with a
/// letter), its sprue (null outside every zone) and whether it is unused.
typedef PlanPart = ({String reference, String? sprue, bool unused});

/// The parts of the plan, given the sprues drawn on [pageId]: a number in a
/// sprue's zone belongs to it (the smallest zone when they overlap). A
/// number read several times (two zones, or twice in one) gives one part:
/// the first one, unused only if every copy is.
List<PlanPart> planParts(
  List<PlanNumber> numbers,
  List<Sprue> sprues,
  int pageId,
) {
  final zoned =
      [
        for (final s in sprues)
          if (s.pageId == pageId)
            if (sprueZone(s) case final z?) (sprue: s, zone: z),
      ]..sort(
        (a, b) => (a.zone.width * a.zone.height).compareTo(
          b.zone.width * b.zone.height,
        ),
      );
  final parts = <String, PlanPart>{};
  for (final n in numbers) {
    final (:x, :y) = n.centre;
    final sprue = zoned
        .where(
          (s) =>
              x >= s.zone.left &&
              x <= s.zone.left + s.zone.width &&
              y >= s.zone.top &&
              y <= s.zone.top + s.zone.height,
        )
        .firstOrNull
        ?.sprue;
    final reference = sprue != null && isLetterSprue(sprue.name)
        ? '${sprue.name}${n.number}'
        : '${n.number}';
    final known = parts[reference];
    parts[reference] = (
      reference: reference,
      sprue: known?.sprue ?? sprue?.name,
      unused: (known?.unused ?? true) && n.unused,
    );
  }
  return parts.values.toList();
}

class PlanPartsRepository {
  const PlanPartsRepository(this._db);

  final AppDatabase _db;

  /// The reading of the kit's parts plan page; null when it has none.
  Stream<PlanReading?> watchReading(int kitId) {
    final query = _db.select(_db.kits).join([
      innerJoin(
        _db.pageReadings,
        _db.pageReadings.pageId.equalsExp(_db.kits.spruePlanPageId),
      ),
    ])..where(_db.kits.id.equals(kitId));
    return query.watch().map((rows) {
      final row = rows.firstOrNull;
      if (row == null) return null;
      final reading = row.readTable(_db.pageReadings);
      final json = jsonDecode(reading.resultJson) as Map<String, dynamic>;
      final numbers = json['planParts'] as List<dynamic>?;
      if (numbers == null) return null;
      return PlanReading(
        pageId: reading.pageId,
        numbers: [
          for (final n in numbers) PlanNumber.fromJson(n as List<dynamic>),
        ],
        validated: json['planValidated'] as bool? ?? false,
      );
    });
  }

  /// Keeps a new reading of the plan, to be checked by Eric.
  Future<void> saveReading(int pageId, List<PlanNumber> numbers) {
    return savePageReading(_db, pageId, {
      'planParts': [for (final n in numbers) n.toJson()],
      'planValidated': false,
    });
  }

  /// Eric corrects whether a number is on a grey background; the parts
  /// follow when the reading is already validated.
  Future<void> setUnused(
    int kitId,
    PlanReading reading,
    int index,
    bool unused,
  ) async {
    final numbers = [...reading.numbers];
    numbers[index] = numbers[index].withUnused(unused);
    await savePageReading(_db, reading.pageId, {
      'planParts': [for (final n in numbers) n.toJson()],
    });
    if (reading.validated) await apply(kitId);
  }

  /// Creates or updates the kit's parts from the plan reading and the
  /// sprue zones, and marks the reading validated. A part the plan no
  /// longer lists goes, unless a colour is placed on it. A part outside
  /// every zone keeps the sprue it had.
  Future<void> apply(int kitId) {
    return _db.transaction(() async {
      final kit = await (_db.select(
        _db.kits,
      )..where((k) => k.id.equals(kitId))).getSingle();
      final pageId = kit.spruePlanPageId;
      if (pageId == null) return;
      final reading = await (_db.select(
        _db.pageReadings,
      )..where((r) => r.pageId.equals(pageId))).getSingleOrNull();
      if (reading == null) return;
      final json = jsonDecode(reading.resultJson) as Map<String, dynamic>;
      final numbers = [
        for (final n in json['planParts'] as List<dynamic>? ?? const [])
          PlanNumber.fromJson(n as List<dynamic>),
      ];
      final sprues = await (_db.select(
        _db.sprues,
      )..where((s) => s.kitId.equals(kitId))).get();
      final wanted = {
        for (final p in planParts(numbers, sprues, pageId)) p.reference: p,
      };
      final existing = {
        for (final p in await (_db.select(
          _db.parts,
        )..where((p) => p.kitId.equals(kitId))).get())
          p.reference: p,
      };
      for (final part in wanted.values) {
        final old = existing[part.reference];
        if (old == null) {
          await _db
              .into(_db.parts)
              .insert(
                PartsCompanion.insert(
                  kitId: kitId,
                  reference: part.reference,
                  sprue: Value(part.sprue),
                  isUnused: Value(part.unused),
                  fromPlan: const Value(true),
                ),
              );
        } else {
          await (_db.update(
            _db.parts,
          )..where((p) => p.id.equals(old.id))).write(
            PartsCompanion(
              sprue: Value(part.sprue ?? old.sprue),
              isUnused: Value(part.unused),
              fromPlan: const Value(true),
            ),
          );
        }
      }
      for (final old in existing.values) {
        if (!old.fromPlan || wanted.containsKey(old.reference)) continue;
        final used = await (_db.select(
          _db.placements,
        )..where((p) => p.partId.equals(old.id))).get();
        if (used.isEmpty) {
          await (_db.delete(_db.parts)..where((p) => p.id.equals(old.id))).go();
        } else {
          await (_db.update(
            _db.parts,
          )..where((p) => p.id.equals(old.id))).write(
            const PartsCompanion(
              fromPlan: Value(false),
              isUnused: Value(false),
            ),
          );
        }
      }
      await savePageReading(_db, pageId, {'planValidated': true});
    });
  }

  /// Parts follow the sprue zones again after one was drawn or moved, once
  /// the plan reading is validated.
  Future<void> refresh(int kitId) async {
    final reading = await watchReading(kitId).first;
    if (reading != null && reading.validated) await apply(kitId);
  }
}

final planPartsRepositoryProvider = Provider<PlanPartsRepository>(
  (ref) => PlanPartsRepository(ref.watch(databaseProvider)),
);

final planReadingProvider = StreamProvider.family<PlanReading?, int>(
  (ref, kitId) => ref.watch(planPartsRepositoryProvider).watchReading(kitId),
);

/// The kit's parts, for the part picker.
final partsProvider = StreamProvider.family<List<Part>, int>((ref, kitId) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.parts)..where((p) => p.kitId.equals(kitId))).watch();
});
