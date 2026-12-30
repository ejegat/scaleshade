import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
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
  });

  final VariantData data;

  /// Colours of the original ticked by the change.
  final Set<int> paintedOriginals;

  /// The rest is only for a variant deleted.
  final bool wasActive;
  final RemovedDecals decals;
  final Set<int> sheetIds;
}

/// Reads and writes the scheme variants of the kits (brick 9): the variants
/// themselves, their matching (one colour for another, 9a) and their
/// touch-ups. Colours are named by the ids the screens show: negative for a
/// colour of the variant (`shownColourId`).
class VariantRepository {
  const VariantRepository(this._db);

  final AppDatabase _db;

  /// The variants of a kit with all they change, in the order made.
  Stream<List<VariantData>> watchVariants(int kitId) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.schemeVariants,
          _db.variantColours,
          _db.variantSwatchTargets,
          _db.variantPlacements,
          _db.variantPlacementColours,
          _db.variantMarkTargets,
          _db.decalPlacementHidden,
        },
      )
      .watch()
      .asyncMap((_) => variantsOf(kitId));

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
        ]);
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
  }) => _change(variantId, (data) async {
    final own = data.targets
        .where((t) => t.swatchId == swatchId && t.targetColourId != null)
        .firstOrNull
        ?.targetColourId;
    if (own != null) {
      await _writeColour(own, asked, potPaintId);
      return;
    }
    final colourId = await _addColour(
      data,
      asked,
      potPaintId: potPaintId,
      fromSwatchId: swatchId,
    );
    await _setTarget(variantId, swatchId, colourId: colourId);
  });

  /// The colour [swatchId] becomes another one of the original (« blanc →
  /// gris de la pastille 7 »).
  Future<VariantSnapshot> replaceBySwatch(
    int variantId,
    int swatchId,
    int targetSwatchId,
  ) => _change(variantId, (data) async {
    if (swatchId == targetSwatchId) {
      await _clearTargets(variantId, swatchId);
    } else {
      await _setTarget(variantId, swatchId, targetSwatchId: targetSwatchId);
    }
  });

  /// « Revenir à l'original »: the colour is unchanged in the variant.
  Future<VariantSnapshot> keepColour(int variantId, int swatchId) =>
      _change(variantId, (_) => _clearTargets(variantId, swatchId));

  /// Pot of a colour of a variant; null: the automatic proposal again.
  Future<void> choosePot(int colourId, int? paintId) =>
      (_db.update(_db.variantColours)..where((c) => c.id.equals(colourId)))
          .write(VariantColoursCompanion(potPaintId: Value(paintId)));

  Future<void> _clearTargets(int variantId, int swatchId) =>
      (_db.delete(_db.variantSwatchTargets)..where(
            (t) => t.variantId.equals(variantId) & t.swatchId.equals(swatchId),
          ))
          .go();

  Future<void> _setTarget(
    int variantId,
    int swatchId, {
    int? colourId,
    int? targetSwatchId,
  }) async {
    await _clearTargets(variantId, swatchId);
    await _db
        .into(_db.variantSwatchTargets)
        .insert(
          VariantSwatchTargetsCompanion.insert(
            variantId: variantId,
            swatchId: swatchId,
            targetColourId: Value(colourId),
            targetSwatchId: Value(targetSwatchId),
          ),
        );
  }

  Future<void> _writeColour(int id, AskedColour asked, int? potPaintId) =>
      (_db.update(_db.variantColours)..where((c) => c.id.equals(id))).write(
        VariantColoursCompanion(
          paintId: Value(asked.paintId),
          manualCode: Value(asked.code.trim().toUpperCase()),
          potPaintId: Value(potPaintId),
        ),
      );

  Future<int> _addColour(
    VariantData data,
    AskedColour asked, {
    int? potPaintId,
    int? fromSwatchId,
  }) {
    final taken = {
      for (final c in data.colours)
        if (c.fromSwatchId == fromSwatchId) c.suffix,
    };
    String suffix(int i) =>
        fromSwatchId == null ? '${i + 1}' : String.fromCharCode(0x61 + i);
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
            potPaintId: Value(potPaintId),
            fromSwatchId: Value(fromSwatchId),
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
  }) => _change(variantId, (data) async {
    // What the part showed until now, ticks included.
    final before = <int, bool>{};
    final own = data.overrideOf(placementId);
    if (own != null) {
      for (final c in data.coloursOf(own)) {
        before[shownColourId(colourId: c.colourId, swatchId: c.swatchId)] =
            c.isPainted;
      }
      await (_db.delete(
        _db.variantPlacementColours,
      )..where((c) => c.variantPlacementId.equals(own.id))).go();
    } else {
      final read = SchemeColours(swatches: const [], data: data);
      for (final c in await _originalColours(placementId)) {
        final id = read.targetOf(c.swatchId);
        before[id] = (before[id] ?? true) && c.isPainted;
      }
    }
    final rowId =
        own?.id ??
        await _db
            .into(_db.variantPlacements)
            .insert(
              VariantPlacementsCompanion.insert(
                variantId: variantId,
                placementId: placementId,
                origin: VariantPlacementOrigin.edit,
              ),
            );
    for (final (i, id) in colours.toSet().indexed) {
      await _db
          .into(_db.variantPlacementColours)
          .insert(
            VariantPlacementColoursCompanion.insert(
              variantPlacementId: rowId,
              colourId: Value(id < 0 ? -id : null),
              swatchId: Value(id < 0 ? null : id),
              isPainted: Value(before[id] ?? false),
              paintAfterStepId: Value(paintAfter[id]),
              sortOrder: Value(i),
            ),
          );
    }
  });

  /// « Rétablir »: the part follows the matching again. Painted in the
  /// variant, it stays so.
  Future<VariantSnapshot> resetPlacement(int variantId, int placementId) {
    var painted = const <int>{};
    return _change(variantId, (data) async {
      final own = data.overrideOf(placementId);
      if (own == null) return;
      painted = await _keepPainted(data, own);
      await (_db.delete(
        _db.variantPlacements,
      )..where((p) => p.id.equals(own.id))).go();
    }, painted: () => painted);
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
    Future<void> Function(VariantData data) change, {
    Set<int> Function()? painted,
  }) => _db.transaction(() async {
    final data = await _data(variantId);
    await change(data);
    await deleteUnusedColours(variantId);
    return VariantSnapshot(data, paintedOriginals: painted?.call() ?? const {});
  });
}

final variantRepositoryProvider = Provider<VariantRepository>(
  (ref) => VariantRepository(ref.watch(databaseProvider)),
);

/// The variants of a kit, in the order made.
final variantsProvider = StreamProvider.family<List<VariantData>, int>(
  (ref, kitId) => ref.watch(variantRepositoryProvider).watchVariants(kitId),
);
