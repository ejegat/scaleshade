import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/database/table_watch.dart';
import '../placements/decal_repository.dart';
import 'variant_data.dart';

/// Variants per kit at most, whatever scheme they start from.
const maxVariants = 4;

/// A fifth variant was asked for.
class TooManyVariantsException implements Exception {
  const TooManyVariantsException();
}

/// A colour as a variant asks for it: a catalogue paint, or a code (a mix,
/// a paint the catalogue does not know).
typedef AskedColour = ({int? paintId, String code});

/// A variant as it was, to put it back (« Annuler »).
class VariantSnapshot {
  const VariantSnapshot(
    this.data, {
    this.paintedOriginals = const {},
    this.wasActive = false,
    this.decals = const [],
    this.sheetIds = const {},
    this.notes = const [],
    this.reshared = 0,
  });

  final VariantData data;

  /// Colours of the original ticked by the change.
  final Set<int> paintedOriginals;

  /// The rest is only for a variant deleted.
  final bool wasActive;
  final RemovedDecals decals;
  final Set<int> sheetIds;
  final List<VariantNote> notes;

  /// Parts and marks that the change sent back « à répartir ».
  final int reshared;
}

/// What a change did besides what it was asked.
class _Effects {
  /// Colours of the original ticked, for a part painted in the variant.
  final painted = <int>{};
  int reshared = 0;
}

/// A colour of a part in a variant, by its shown id.
typedef _OwnColour = ({bool painted, int? after});

/// Reads and writes the scheme variants of the kits (brick 9): the variants
/// themselves, their matching (one colour for another, 9a) and their
/// touch-ups. Colours are named by the ids the screens show: negative for a
/// colour of the variant (`shownColourId`).
class VariantRepository {
  const VariantRepository(this._db);

  final AppDatabase _db;

  /// The variants of a kit with all they change, in the order made.
  Stream<List<VariantData>> watchVariants(int kitId) => _db.watchTables({
    _db.schemeVariants,
    _db.variantColours,
    _db.variantSwatchTargets,
    _db.variantPlacements,
    _db.variantPlacementColours,
    _db.variantMarkTargets,
    _db.decalPlacementHidden,
  }, () => variantsOf(kitId));

  Future<List<VariantData>> variantsOf(int kitId) async {
    final variants =
        await (_db.select(_db.schemeVariants)
              ..where((v) => v.kitId.equals(kitId))
              ..orderBy([
                (v) => OrderingTerm.asc(v.sortOrder),
                (v) => OrderingTerm.asc(v.id),
              ]))
            .get();
    return [for (final v in variants) await _dataOf(v)];
  }

  Future<VariantData> _dataOf(SchemeVariant variant) async {
    final id = variant.id;
    final placements = await (_db.select(
      _db.variantPlacements,
    )..where((p) => p.variantId.equals(id))).get();
    return VariantData(
      variant: variant,
      colours:
          await (_db.select(_db.variantColours)
                ..where((c) => c.variantId.equals(id))
                ..orderBy([(c) => OrderingTerm.asc(c.id)]))
              .get(),
      targets:
          await (_db.select(_db.variantSwatchTargets)
                ..where((t) => t.variantId.equals(id))
                ..orderBy([
                  (t) => OrderingTerm.asc(t.sortOrder),
                  (t) => OrderingTerm.asc(t.id),
                ]))
              .get(),
      placements: placements,
      placementColours:
          await (_db.select(_db.variantPlacementColours)
                ..where(
                  (c) => c.variantPlacementId.isInQuery(
                    _db.selectOnly(_db.variantPlacements)
                      ..addColumns([_db.variantPlacements.id])
                      ..where(_db.variantPlacements.variantId.equals(id)),
                  ),
                )
                ..orderBy([
                  (c) => OrderingTerm.asc(c.sortOrder),
                  (c) => OrderingTerm.asc(c.id),
                ]))
              .get(),
      markTargets: await (_db.select(
        _db.variantMarkTargets,
      )..where((t) => t.variantId.equals(id))).get(),
      hiddenDecals: {
        for (final h in await (_db.select(
          _db.decalPlacementHidden,
        )..where((h) => h.variantId.equals(id))).get())
          h.placementId,
      },
    );
  }

  Future<VariantData> _data(int variantId) async => _dataOf(
    await (_db.select(
      _db.schemeVariants,
    )..where((v) => v.id.equals(variantId))).getSingle(),
  );

  // --- The variants ---------------------------------------------------------

  /// A new variant starting from scheme [baseScheme]; it changes nothing
  /// yet. Throws [TooManyVariantsException] past [maxVariants].
  Future<int> create(int kitId, String name, {String? baseScheme}) =>
      _db.transaction(() async {
        final existing = await (_db.select(
          _db.schemeVariants,
        )..where((v) => v.kitId.equals(kitId))).get();
        if (existing.length >= maxVariants) {
          throw const TooManyVariantsException();
        }
        return _db
            .into(_db.schemeVariants)
            .insert(
              SchemeVariantsCompanion.insert(
                kitId: kitId,
                name: name.trim(),
                baseScheme: Value(baseScheme),
                sortOrder: existing.fold(
                  0,
                  (m, v) => v.sortOrder >= m ? v.sortOrder + 1 : m,
                ),
              ),
            );
      });

  /// « Dupliquer »: a new variant with the colours, the matching, the parts
  /// set by hand, the decals left out and the notes of [variantId]. A sheet
  /// of decals kept for it is not shared: it stays with [variantId], with
  /// the decals laid from it. Throws [TooManyVariantsException].
  Future<int> duplicate(int variantId, String name) =>
      _db.transaction(() async {
        final data = await _data(variantId);
        final id = await create(
          data.variant.kitId,
          name,
          baseScheme: data.variant.baseScheme,
        );
        final colours = <int, int>{
          for (final c in data.colours)
            c.id: await _db
                .into(_db.variantColours)
                .insert(
                  c
                      .toCompanion(false)
                      .copyWith(id: const Value.absent(), variantId: Value(id)),
                ),
        };
        Value<int?> colour(int? old) => Value(colours[old]);
        for (final p in data.placements) {
          final own = await _db
              .into(_db.variantPlacements)
              .insert(
                p
                    .toCompanion(false)
                    .copyWith(id: const Value.absent(), variantId: Value(id)),
              );
          for (final c in data.coloursOf(p)) {
            await _db
                .into(_db.variantPlacementColours)
                .insert(
                  c
                      .toCompanion(false)
                      .copyWith(
                        id: const Value.absent(),
                        variantPlacementId: Value(own),
                        colourId: colour(c.colourId),
                      ),
                );
          }
        }
        final notes = await (_db.select(
          _db.variantNotes,
        )..where((n) => n.variantId.equals(variantId))).get();
        final kept = await (_db.select(
          _db.keptPaintsBefore,
        )..where((k) => k.variantId.equals(variantId))).get();
        await _db.batch((batch) {
          batch
            ..insertAll(_db.keptPaintsBefore, [
              for (final k in kept)
                k
                    .toCompanion(false)
                    .copyWith(id: const Value.absent(), variantId: Value(id)),
            ])
            ..insertAll(_db.variantSwatchTargets, [
              for (final t in data.targets)
                t
                    .toCompanion(false)
                    .copyWith(
                      id: const Value.absent(),
                      variantId: Value(id),
                      targetColourId: colour(t.targetColourId),
                    ),
            ])
            ..insertAll(_db.variantMarkTargets, [
              for (final t in data.markTargets)
                t
                    .toCompanion(false)
                    .copyWith(
                      id: const Value.absent(),
                      variantId: Value(id),
                      colourId: colour(t.colourId),
                    ),
            ])
            ..insertAll(_db.decalPlacementHidden, [
              for (final d in data.hiddenDecals)
                DecalPlacementHiddenCompanion.insert(
                  placementId: d,
                  variantId: id,
                ),
            ])
            ..insertAll(_db.variantNotes, [
              for (final n in notes) n.copyWith(variantId: id),
            ]);
        });
        return id;
      });

  Future<void> rename(int variantId, String name) =>
      (_db.update(_db.schemeVariants)..where((v) => v.id.equals(variantId)))
          .write(SchemeVariantsCompanion(name: Value(name.trim())));

  /// « Choisir pour la réalisation »: [variantId], or null for the original.
  /// The kit goes to the scheme the variant starts from. Nothing painted or
  /// laid is lost.
  Future<void> choose(int kitId, int? variantId) => _db.transaction(() async {
    final variant = variantId == null
        ? null
        : await (_db.select(
            _db.schemeVariants,
          )..where((v) => v.id.equals(variantId))).getSingle();
    await (_db.update(_db.kits)..where((k) => k.id.equals(kitId))).write(
      KitsCompanion(
        activeVariantId: Value(variantId),
        scheme: Value.absentIfNull(variant?.baseScheme),
      ),
    );
  });

  /// Deletes a variant, its colours, its touch-ups and its decals; the
  /// original is active again if it was. Returns it for [restore].
  Future<VariantSnapshot> delete(int variantId) => _db.transaction(() async {
    final data = await _data(variantId);
    final kit = await (_db.select(
      _db.kits,
    )..where((k) => k.id.equals(data.variant.kitId))).getSingle();
    final wasActive = kit.activeVariantId == variantId;
    // Parts painted in this variant stay painted.
    final painted = <int>{};
    for (final p in data.placements) {
      painted.addAll(await _keepPainted(data, p));
    }
    final decals = <RemovedDecal>[];
    for (final d in await (_db.select(
      _db.decalPlacements,
    )..where((d) => d.variantId.equals(variantId))).get()) {
      decals.addAll(await DecalRepository(_db).deletePlacement(d.id));
    }
    final sheets = await (_db.select(
      _db.decalSheets,
    )..where((s) => s.variantId.equals(variantId))).get();
    final notes = await (_db.select(
      _db.variantNotes,
    )..where((n) => n.variantId.equals(variantId))).get();
    if (wasActive) await choose(kit.id, null);
    await (_db.delete(
      _db.schemeVariants,
    )..where((v) => v.id.equals(variantId))).go();
    return VariantSnapshot(
      data,
      paintedOriginals: painted,
      wasActive: wasActive,
      decals: decals,
      sheetIds: {for (final s in sheets) s.id},
      notes: notes,
    );
  });

  /// Puts a variant back as [snapshot] kept it, deleted or changed since.
  Future<void> restore(VariantSnapshot snapshot) => _db.transaction(() async {
    final data = snapshot.data;
    final id = data.id;
    await _db
        .into(_db.schemeVariants)
        .insertOnConflictUpdate(data.variant.toCompanion(false));
    await (_db.delete(
      _db.variantColours,
    )..where((c) => c.variantId.equals(id))).go();
    await (_db.delete(
      _db.variantSwatchTargets,
    )..where((t) => t.variantId.equals(id))).go();
    await (_db.delete(
      _db.variantPlacements,
    )..where((p) => p.variantId.equals(id))).go();
    await (_db.delete(
      _db.variantMarkTargets,
    )..where((t) => t.variantId.equals(id))).go();
    await (_db.delete(
      _db.decalPlacementHidden,
    )..where((h) => h.variantId.equals(id))).go();
    await _db.batch((batch) {
      batch
        ..insertAll(_db.variantColours, data.colours)
        ..insertAll(_db.variantSwatchTargets, data.targets)
        ..insertAll(_db.variantPlacements, data.placements)
        ..insertAll(_db.variantPlacementColours, data.placementColours)
        ..insertAll(_db.variantMarkTargets, data.markTargets)
        ..insertAll(_db.decalPlacementHidden, [
          for (final d in data.hiddenDecals)
            DecalPlacementHiddenCompanion.insert(placementId: d, variantId: id),
        ])
        ..insertAllOnConflictUpdate(_db.variantNotes, snapshot.notes);
    });
    await (_db.update(_db.placementColours)
          ..where((c) => c.id.isIn(snapshot.paintedOriginals)))
        .write(const PlacementColoursCompanion(isPainted: Value(false)));
    await (_db.update(_db.decalSheets)
          ..where((s) => s.id.isIn(snapshot.sheetIds)))
        .write(DecalSheetsCompanion(variantId: Value(id)));
    if (snapshot.decals.isNotEmpty) {
      await DecalRepository(_db).restore(snapshot.decals);
    }
    if (snapshot.wasActive) await choose(data.variant.kitId, id);
  });

  // --- Matching -------------------------------------------------------------

  /// The colour [swatchId] of the original becomes [asked] everywhere
  /// (« blanc → noir »), painted from [potPaintId] (null: the automatic
  /// proposal). Its number stays (5a) when it is changed again.
  Future<VariantSnapshot> replaceColour(
    int variantId,
    int swatchId,
    AskedColour asked, {
    int? potPaintId,
  }) => _changeMatching(variantId, (data) async {
    final own = data.targets
        .where((t) => t.swatchId == swatchId && t.targetColourId != null)
        .firstOrNull
        ?.targetColourId;
    final colourId = own ?? await _addColour(data, asked, from: swatchId);
    await _writeColour(colourId, asked, potPaintId);
    await _setTarget(variantId, swatchId, -colourId);
  });

  /// The colour [swatchId] becomes another one of the original (« blanc →
  /// gris de la pastille 7 »).
  Future<VariantSnapshot> replaceBySwatch(
    int variantId,
    int swatchId,
    int targetSwatchId,
  ) => _changeMatching(variantId, (data) async {
    if (swatchId == targetSwatchId) {
      await _clearTargets(variantId, swatchId);
    } else {
      await _setTarget(variantId, swatchId, targetSwatchId);
    }
  });

  /// « Revenir à l'original »: the colour is unchanged in the variant.
  Future<VariantSnapshot> keepColour(int variantId, int swatchId) =>
      _changeMatching(variantId, (_) => _clearTargets(variantId, swatchId));

  /// « + Ajouter une couleur »: [swatchId] also becomes [asked], or the
  /// colour [targetSwatchId] of the original (itself: « garder le blanc »
  /// for some parts). Its parts are then to be shared out. An unchanged
  /// colour keeps itself as its first target.
  Future<VariantSnapshot> addTarget(
    int variantId,
    int swatchId, {
    AskedColour? asked,
    int? targetSwatchId,
  }) => _changeMatching(variantId, (data) async {
    final read = SchemeColours(swatches: const [], data: data);
    if (!read.isReplaced(swatchId)) {
      await _insertTarget(variantId, swatchId, swatchId, 0);
    }
    final id = asked == null
        ? targetSwatchId!
        : -await _addColour(data, asked, from: swatchId);
    if (read.targetsOf(swatchId).contains(id)) return;
    final last = data.targets.fold(
      0,
      (m, t) => t.sortOrder > m ? t.sortOrder : m,
    );
    await _insertTarget(variantId, swatchId, id, last + 1);
  });

  /// One of the colours [swatchId] becomes, [target] (shown id), is now
  /// [asked] or the original's [targetSwatchId]: the parts that took it
  /// follow.
  Future<VariantSnapshot> changeTarget(
    int variantId,
    int swatchId,
    int target, {
    AskedColour? asked,
    int? targetSwatchId,
  }) {
    var id = target;
    return _changeMatching(variantId, (data) async {
      if (asked != null && target < 0) {
        return _writeColour(-target, asked, null);
      }
      id = asked == null
          ? targetSwatchId!
          : -await _addColour(data, asked, from: swatchId);
      final row = _targetRow(data, swatchId, target);
      await (_db.update(
        _db.variantSwatchTargets,
      )..where((t) => t.id.equals(row.id))).write(
        VariantSwatchTargetsCompanion(
          targetColourId: Value(id < 0 ? -id : null),
          targetSwatchId: Value(id < 0 ? null : id),
        ),
      );
    }, renamed: () => (swatchId: swatchId, from: target, to: id));
  }

  /// « Retirer » one of the colours [swatchId] becomes: the parts that took
  /// it are to share out again ([VariantSnapshot.reshared]); with a single
  /// colour left, it applies to all.
  Future<VariantSnapshot> removeTarget(
    int variantId,
    int swatchId,
    int target,
  ) => _changeMatching(variantId, (data) async {
    final row = _targetRow(data, swatchId, target);
    await (_db.delete(
      _db.variantSwatchTargets,
    )..where((t) => t.id.equals(row.id))).go();
    final left = [
      for (final t in data.targets)
        if (t.swatchId == swatchId && t.id != row.id) t,
    ];
    if (left case [final last] when last.targetSwatchId == swatchId) {
      await _clearTargets(variantId, swatchId);
    }
  });

  VariantSwatchTarget _targetRow(VariantData data, int swatchId, int target) =>
      data.targets.firstWhere(
        (t) =>
            t.swatchId == swatchId &&
            shownColourId(
                  colourId: t.targetColourId,
                  swatchId: t.targetSwatchId,
                ) ==
                target,
      );

  /// Pot of a colour of a variant; null: the automatic proposal again.
  Future<void> choosePot(int colourId, int? paintId) =>
      (_db.update(_db.variantColours)..where((c) => c.id.equals(colourId)))
          .write(VariantColoursCompanion(potPaintId: Value(paintId)));

  Future<void> _clearTargets(int variantId, int swatchId) =>
      (_db.delete(_db.variantSwatchTargets)..where(
            (t) => t.variantId.equals(variantId) & t.swatchId.equals(swatchId),
          ))
          .go();

  /// [swatchId] becomes [target] (shown id) and nothing else.
  Future<void> _setTarget(int variantId, int swatchId, int target) async {
    await _clearTargets(variantId, swatchId);
    await _insertTarget(variantId, swatchId, target, 0);
  }

  Future<void> _insertTarget(
    int variantId,
    int swatchId,
    int target,
    int order,
  ) => _db
      .into(_db.variantSwatchTargets)
      .insert(
        VariantSwatchTargetsCompanion.insert(
          variantId: variantId,
          swatchId: swatchId,
          sortOrder: Value(order),
          targetColourId: Value(target < 0 ? -target : null),
          targetSwatchId: Value(target < 0 ? null : target),
        ),
      );

  /// A change of the matching, then what was shared out follows it.
  Future<VariantSnapshot> _changeMatching(
    int variantId,
    Future<void> Function(VariantData data) change, {
    ({int swatchId, int from, int to}) Function()? renamed,
  }) => _change(variantId, (data, effects) async {
    await change(data);
    await _followMatching(data, effects, renamed?.call());
  });

  /// Brings what was shared out in line with the matching changed since
  /// [before]: a part keeps the colours still possible and takes the new
  /// ones of its other colours; without any left, it is to share out again.
  /// Nothing left to choose, it follows the matching. Touch-ups stay.
  Future<void> _followMatching(
    VariantData before,
    _Effects effects,
    ({int swatchId, int from, int to})? renamed,
  ) async {
    final was = SchemeColours(swatches: const [], data: before);
    final data = await _data(before.id);
    final now = SchemeColours(swatches: const [], data: data);
    int rename(int swatchId, int id) =>
        renamed != null && renamed.swatchId == swatchId && renamed.from == id
        ? renamed.to
        : id;

    for (final own in data.placements) {
      if (own.origin != VariantPlacementOrigin.split) continue;
      final originals = await _originalColours(own.placementId);
      final had = _ownColours(data, own);
      final colours = <int, _OwnColour>{};
      var again = false;
      for (final c in originals) {
        final targets = now.targetsOf(c.swatchId);
        final possible = was.targetsOf(c.swatchId);
        if (targets.length == 1) {
          final kept = possible.map((id) => had[id]).nonNulls.firstOrNull;
          colours.putIfAbsent(
            targets.single,
            () => kept ?? (painted: c.isPainted, after: c.paintAfterStepId),
          );
          continue;
        }
        final kept = {
          if (possible.length > 1)
            for (final id in possible)
              if (had[id] case final colour?
                  when targets.contains(rename(c.swatchId, id)))
                rename(c.swatchId, id): colour,
        };
        if (kept.isEmpty) again = true;
        colours.addAll(kept);
      }
      final split = originals.any((c) => now.isSplit(c.swatchId));
      if (again || !split) {
        effects.painted.addAll(await _keepPainted(data, own));
        await (_db.delete(
          _db.variantPlacements,
        )..where((p) => p.id.equals(own.id))).go();
        if (again) effects.reshared++;
      } else {
        // What the original changed meanwhile is still to check.
        await _writeOwn(
          data,
          own.placementId,
          own.origin,
          colours,
          seen: false,
        );
      }
    }

    final marks = {
      for (final m
          in await (_db.select(_db.colourMarks)..where(
                (m) => m.id.isIn([for (final t in data.markTargets) t.markId]),
              ))
              .get())
        m.id: m.swatchId,
    };
    for (final t in data.markTargets) {
      final swatchId = marks[t.markId]!;
      final targets = now.targetsOf(swatchId);
      final had = shownColourId(colourId: t.colourId, swatchId: t.swatchId);
      final id = rename(swatchId, had);
      if (targets.length > 1 && targets.contains(id)) {
        if (id != had) await _writeMark(before.id, t.markId, id);
        continue;
      }
      await (_db.delete(
        _db.variantMarkTargets,
      )..where((m) => m.id.equals(t.id))).go();
      if (targets.length > 1) effects.reshared++;
    }
  }

  Future<void> _writeColour(int id, AskedColour asked, int? potPaintId) =>
      (_db.update(_db.variantColours)..where((c) => c.id.equals(id))).write(
        VariantColoursCompanion(
          paintId: Value(asked.paintId),
          manualCode: Value(asked.code.trim().toUpperCase()),
          potPaintId: Value(potPaintId),
        ),
      );

  /// A colour from the original's [from] (5a), or an added one (V1).
  Future<int> _addColour(VariantData data, AskedColour asked, {int? from}) {
    final taken = {
      for (final c in data.colours)
        if (c.fromSwatchId == from) c.suffix,
    };
    String suffix(int i) =>
        from == null ? '${i + 1}' : String.fromCharCode(0x61 + i);
    var rank = 0;
    while (taken.contains(suffix(rank))) {
      rank++;
    }
    return _db
        .into(_db.variantColours)
        .insert(
          VariantColoursCompanion.insert(
            variantId: data.id,
            paintId: Value(asked.paintId),
            manualCode: Value(asked.code.trim().toUpperCase()),
            fromSwatchId: Value(from),
            suffix: suffix(rank),
            sortOrder: Value(rank),
          ),
        );
  }

  // --- Touch-ups ------------------------------------------------------------

  /// « + Nouvelle couleur » of a touch-up (V1…), as the screens name it. It
  /// goes again if nothing uses it ([deleteUnusedColours]).
  Future<int> addColour(int variantId, AskedColour asked) =>
      _db.transaction(() async {
        final id = await _addColour(await _data(variantId), asked);
        return shownColourId(colourId: id);
      });

  /// Touches up a placed part: its colours in the variant are [colours]
  /// (shown ids; empty: « Aucune »), painted before assembly unless
  /// [paintAfter] says after which step. A colour it had keeps its tick.
  Future<VariantSnapshot> retouch(
    int variantId,
    int placementId,
    Iterable<int> colours, {
    Map<int, int?> paintAfter = const {},
  }) => _change(variantId, (data, _) async {
    final before = await _shownColours(data, placementId);
    await _writeOwn(data, placementId, VariantPlacementOrigin.edit, {
      for (final id in colours)
        id: (painted: before[id]?.painted ?? false, after: paintAfter[id]),
    });
  });

  /// Paints [colour], the only one of each of these placed parts, after
  /// [stepId] is assembled, in this variant only (lot 17c).
  Future<VariantSnapshot> paintAfter(
    int variantId,
    Set<int> placementIds,
    int colour,
    int stepId,
  ) => _change(variantId, (data, _) async {
    for (final id in placementIds) {
      final before = await _shownColours(data, id);
      await _writeOwn(data, id, VariantPlacementOrigin.edit, {
        colour: (painted: before[colour]?.painted ?? false, after: stepId),
      });
    }
  });

  /// « Répartir »: among the colours that those of the part become, it takes
  /// [chosen] (shown ids, one or more for each colour that becomes several);
  /// its other colours follow the matching. Each keeps the tick and the
  /// timing of the colour it stands for.
  Future<VariantSnapshot> share(
    int variantId,
    int placementId,
    Set<int> chosen,
  ) => _change(variantId, (data, _) async {
    final read = SchemeColours(swatches: const [], data: data);
    final before = await _shownColours(data, placementId);
    final colours = <int, _OwnColour>{};
    for (final c in await _originalColours(placementId)) {
      final targets = read.targetsOf(c.swatchId);
      final taken = targets.length == 1
          ? targets
          : targets.where(chosen.contains).toList();
      if (taken.isEmpty) {
        throw ArgumentError.value(chosen, 'chosen', 'no colour for $c');
      }
      for (final id in taken) {
        colours.putIfAbsent(
          id,
          () => before[id] ?? (painted: c.isPainted, after: c.paintAfterStepId),
        );
      }
    }
    await _writeOwn(data, placementId, VariantPlacementOrigin.split, colours);
  });

  /// « Répartir » a mark that no part explains: it is [colour] (shown id).
  Future<VariantSnapshot> shareMark(int variantId, int markId, int colour) =>
      _change(variantId, (_, _) => _writeMark(variantId, markId, colour));

  Future<void> _writeMark(int variantId, int markId, int colour) async {
    await (_db.delete(_db.variantMarkTargets)..where(
          (m) => m.variantId.equals(variantId) & m.markId.equals(markId),
        ))
        .go();
    await _db
        .into(_db.variantMarkTargets)
        .insert(
          VariantMarkTargetsCompanion.insert(
            variantId: variantId,
            markId: markId,
            colourId: Value(colour < 0 ? -colour : null),
            swatchId: Value(colour < 0 ? null : colour),
          ),
        );
  }

  /// « Garder »: the original changed, the part's own colours still do.
  Future<VariantSnapshot> keepOwn(int variantId, int placementId) =>
      _change(variantId, (data, _) async {
        final own = data.overrideOf(placementId);
        if (own == null) return;
        await _writeOwn(data, placementId, own.origin, _ownColours(data, own));
      });

  /// « Rétablir »: the part follows the matching again. Painted in the
  /// variant, it stays so.
  Future<VariantSnapshot> resetPlacement(int variantId, int placementId) =>
      _change(variantId, (data, effects) async {
        final own = data.overrideOf(placementId);
        if (own == null) return;
        effects.painted.addAll(await _keepPainted(data, own));
        await (_db.delete(
          _db.variantPlacements,
        )..where((p) => p.id.equals(own.id))).go();
      });

  Map<int, _OwnColour> _ownColours(VariantData data, VariantPlacement own) => {
    for (final c in data.coloursOf(own))
      shownColourId(colourId: c.colourId, swatchId: c.swatchId): (
        painted: c.isPainted,
        after: c.paintAfterStepId,
      ),
  };

  /// What the part shows in the variant, ticks and timings included.
  Future<Map<int, _OwnColour>> _shownColours(
    VariantData data,
    int placementId,
  ) async {
    if (data.overrideOf(placementId) case final own?) {
      return _ownColours(data, own);
    }
    final read = SchemeColours(swatches: const [], data: data);
    final shown = <int, _OwnColour>{};
    for (final c in await _originalColours(placementId)) {
      for (final id in read.targetsOf(c.swatchId)) {
        shown[id] = (
          painted: (shown[id]?.painted ?? true) && c.isPainted,
          after: shown.containsKey(id) ? shown[id]!.after : c.paintAfterStepId,
        );
      }
    }
    return shown;
  }

  /// Sets the colours of a part in the variant. [seen]: Eric has the
  /// original's colours before his eyes, there is nothing left to check.
  Future<void> _writeOwn(
    VariantData data,
    int placementId,
    VariantPlacementOrigin origin,
    Map<int, _OwnColour> colours, {
    bool seen = true,
  }) async {
    final own = data.overrideOf(placementId);
    final originals = seen
        ? [for (final c in await _originalColours(placementId)) c.swatchId]
              .join(',')
        : null;
    final int rowId;
    if (own == null) {
      rowId = await _db
          .into(_db.variantPlacements)
          .insert(
            VariantPlacementsCompanion.insert(
              variantId: data.id,
              placementId: placementId,
              origin: origin,
              originalColours: Value(originals),
              colourCount: Value(colours.length),
            ),
          );
    } else {
      rowId = own.id;
      await (_db.update(
        _db.variantPlacements,
      )..where((p) => p.id.equals(rowId))).write(
        VariantPlacementsCompanion(
          origin: Value(origin),
          originalColours: Value.absentIfNull(originals),
          colourCount: Value(colours.length),
        ),
      );
      await (_db.delete(
        _db.variantPlacementColours,
      )..where((c) => c.variantPlacementId.equals(rowId))).go();
    }
    for (final (i, MapEntry(key: id, value: colour))
        in colours.entries.indexed) {
      await _db
          .into(_db.variantPlacementColours)
          .insert(
            VariantPlacementColoursCompanion.insert(
              variantPlacementId: rowId,
              colourId: Value(id < 0 ? -id : null),
              swatchId: Value(id < 0 ? null : id),
              isPainted: Value(colour.painted),
              paintAfterStepId: Value(colour.after),
              sortOrder: Value(i),
            ),
          );
    }
  }

  Future<List<PlacementColour>> _originalColours(int placementId) =>
      (_db.select(
        _db.placementColours,
      )..where((c) => c.placementId.equals(placementId))).get();

  /// Before the touch-up [placement] goes: a part all painted in it is
  /// ticked in the original. Returns the colours ticked.
  Future<Set<int>> _keepPainted(
    VariantData data,
    VariantPlacement placement,
  ) async {
    final colours = data.coloursOf(placement);
    if (colours.isEmpty || !colours.every((c) => c.isPainted)) return const {};
    final ids = {
      for (final c in await _originalColours(placement.placementId))
        if (!c.isPainted) c.id,
    };
    await (_db.update(_db.placementColours)..where((c) => c.id.isIn(ids)))
        .write(const PlacementColoursCompanion(isPainted: Value(true)));
    return ids;
  }

  // --- Decals ---------------------------------------------------------------

  /// « Ne pas poser » a decal of the original in the variant, or lay it
  /// again.
  Future<void> setDecalHidden(int variantId, int placementId, bool hidden) =>
      hidden
      ? _db
            .into(_db.decalPlacementHidden)
            .insert(
              DecalPlacementHiddenCompanion.insert(
                placementId: placementId,
                variantId: variantId,
              ),
              mode: InsertMode.insertOrIgnore,
            )
      : (_db.delete(_db.decalPlacementHidden)..where(
              (h) =>
                  h.placementId.equals(placementId) &
                  h.variantId.equals(variantId),
            ))
            .go();

  /// Keeps an aftermarket sheet for a variant of its kit; null: for every
  /// scheme.
  Future<void> keepSheetFor(int sheetId, int? variantId) =>
      (_db.update(_db.decalSheets)..where((s) => s.id.equals(sheetId))).write(
        DecalSheetsCompanion(variantId: Value(variantId)),
      );

  // --------------------------------------------------------------------------

  /// Colours of the variant used by nothing go; they would be bought.
  Future<void> deleteUnusedColours(int variantId) async {
    final data = await _data(variantId);
    final used = {
      for (final t in data.targets) ?t.targetColourId,
      for (final c in data.placementColours) ?c.colourId,
      for (final m in data.markTargets) ?m.colourId,
    };
    await (_db.delete(
      _db.variantColours,
    )..where((c) => c.variantId.equals(variantId) & c.id.isNotIn(used))).go();
  }

  /// Makes a change to a variant and returns it as it was before.
  Future<VariantSnapshot> _change(
    int variantId,
    Future<void> Function(VariantData data, _Effects effects) change,
  ) => _db.transaction(() async {
    final data = await _data(variantId);
    final effects = _Effects();
    await change(data, effects);
    await deleteUnusedColours(variantId);
    return VariantSnapshot(
      data,
      paintedOriginals: effects.painted,
      reshared: effects.reshared,
    );
  });
}

final variantRepositoryProvider = Provider<VariantRepository>(
  (ref) => VariantRepository(ref.watch(databaseProvider)),
);

/// The variants of a kit, in the order made.
final variantsProvider = StreamProvider.family<List<VariantData>, int>(
  (ref, kitId) => ref.watch(variantRepositoryProvider).watchVariants(kitId),
);
