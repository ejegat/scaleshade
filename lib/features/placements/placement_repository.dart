import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import 'label_box.dart';
import '../parts/parts_repository.dart';
import '../variants/variant_painting.dart';

export '../parts/parts_repository.dart'
    show
        comparePartReferences,
        isLetterSprue,
        normalizePartReference,
        partsProvider,
        sprueOf,
        sprueTitle,
        spruesProvider;

/// A part placed at a step, with its colours (none: fitted unpainted).
class PlacedPart {
  const PlacedPart(
    this.placement,
    this.part,
    this.colours, {
    this.labels = const [],
    this.retouched = false,
    this.unsettled = const {},
    this.toCheck = false,
  });

  final Placement placement;
  final Part part;

  /// In the order they were given.
  final List<PlacementColour> colours;

  /// Other prints of the part's reference on the page (brick 7e), besides
  /// the placement's own point.
  final List<PlacementLabel> labels;

  /// Its colours were set by hand in the variant shown (brick 9).
  final bool retouched;

  /// One of its colours becomes several in the variant shown and Eric has
  /// not said which it takes: [colours] has them all (brick 9b).
  bool get toShare => unsettled.isNotEmpty;

  /// The colours it may take, while [toShare].
  final Set<int> unsettled;

  /// The original changed since its colours were set in the variant.
  final bool toCheck;

  String get partLabel => part.reference;

  /// One entry per colour, as the workbench counts them.
  List<PlacedSwatch> get swatches => [
    for (final c in colours)
      PlacedSwatch(placement, part, c, toShare: unsettled.contains(c.swatchId)),
  ];
}

/// The colours of [colours] gathered by placed part, in order.
List<PlacedPart> placedPartsOf(Iterable<PlacedSwatch> colours) {
  final byId = <int, List<PlacedSwatch>>{};
  for (final c in colours) {
    byId.putIfAbsent(c.placement.id, () => []).add(c);
  }
  return [
    for (final list in byId.values)
      PlacedPart(
        list.first.placement,
        list.first.part,
        [for (final c in list) c.colour],
        unsettled: {
          for (final c in list)
            if (c.toShare) c.swatchId,
        },
      ),
  ];
}

/// One colour of a placed part: what the workbench ticks as painted.
class PlacedSwatch {
  const PlacedSwatch(
    this.placement,
    this.part,
    this.colour, {
    this.toShare = false,
  });

  final Placement placement;
  final Part part;
  final PlacementColour colour;

  /// One of the colours its part may take ([PlacedPart.unsettled]).
  final bool toShare;

  /// Id of the colour row ([PlacementRepository.setPainted]).
  int get id => colour.id;
  int get swatchId => colour.swatchId;
  bool get isPainted => colour.isPainted;

  /// Stored "paint after" step (ergonomics lot 6); null = before assembly.
  /// Read it through `effectivePaintAfter` (`paint_timing.dart`).
  int? get paintAfterStepId => colour.paintAfterStepId;
  int get stepId => placement.stepId;
  int get pageId => placement.pageId;

  String get partLabel => part.reference;
}

/// "Paint after" values of colours and marks by id, before a change.
typedef PaintAfterSnapshot = ({Map<int, int?> colours, Map<int, int?> marks});

/// Reads and writes a kit's placements (a part placed at a step, with its
/// colours) and colour marks. Sprues and parts: PartsRepository.
class PlacementRepository {
  const PlacementRepository(this._db);

  final AppDatabase _db;

  PartsRepository get _parts => PartsRepository(_db);

  /// The placed parts of the kit, every step, with their colours.
  Stream<List<PlacedPart>> watchPlacedParts(int kitId) {
    final query =
        _db.select(_db.placements).join([
            innerJoin(
              _db.buildSteps,
              _db.buildSteps.id.equalsExp(_db.placements.stepId),
            ),
            innerJoin(_db.parts, _db.parts.id.equalsExp(_db.placements.partId)),
            leftOuterJoin(
              _db.placementColours,
              _db.placementColours.placementId.equalsExp(_db.placements.id),
            ),
            leftOuterJoin(
              _db.placementLabels,
              _db.placementLabels.placementId.equalsExp(_db.placements.id),
            ),
          ])
          ..where(_db.buildSteps.kitId.equals(kitId))
          ..orderBy([
            OrderingTerm.asc(_db.placements.id),
            OrderingTerm.asc(_db.placementColours.id),
            OrderingTerm.asc(_db.placementLabels.id),
          ]);
    return query.watch().map((rows) {
      final placements = <int, Placement>{};
      final parts = <int, Part>{};
      // A placement with colours and labels comes once per pair: by id.
      final colours = <int, Map<int, PlacementColour>>{};
      final labels = <int, Map<int, PlacementLabel>>{};
      for (final row in rows) {
        final placement = row.readTable(_db.placements);
        placements[placement.id] = placement;
        parts[placement.id] = row.readTable(_db.parts);
        final colourMap = colours.putIfAbsent(placement.id, () => {});
        if (row.readTableOrNull(_db.placementColours) case final colour?) {
          colourMap[colour.id] = colour;
        }
        final labelMap = labels.putIfAbsent(placement.id, () => {});
        if (row.readTableOrNull(_db.placementLabels) case final label?) {
          labelMap[label.id] = label;
        }
      }
      return [
        for (final MapEntry(:key, :value) in placements.entries)
          PlacedPart(
            value,
            parts[key]!,
            colours[key]!.values.toList(),
            labels: labels[key]!.values.toList(),
          ),
      ];
    });
  }

  /// Every colour placed on the kit's parts, every step.
  Stream<List<PlacedSwatch>> watchPlacements(int kitId) =>
      watchPlacedParts(kitId)
          .map((parts) => [for (final p in parts) ...p.swatches]);

  /// The colour marks of the kit, every step.
  Stream<List<ColourMark>> watchColourMarks(int kitId) {
    final query =
        _db.select(_db.colourMarks).join([
            innerJoin(
              _db.buildSteps,
              _db.buildSteps.id.equalsExp(_db.colourMarks.stepId),
            ),
          ])
          ..where(_db.buildSteps.kitId.equals(kitId))
          ..orderBy([OrderingTerm.asc(_db.colourMarks.id)]);
    return query.watch().map(
      (rows) => [for (final row in rows) row.readTable(_db.colourMarks)],
    );
  }

  /// Places part [partReference] at a point of a page (fractions 0 to 1)
  /// with colour [swatchId], if any. A part already placed on that page of
  /// the step gets the colour instead. A part not declared yet is added
  /// ([sprue] names its sprue when the reference has no letter, "26").
  /// Returns the placement's id.
  Future<int> addPlacement({
    required int kitId,
    required int stepId,
    required int pageId,
    required String partReference,
    int? swatchId,
    String? sprue,
    required double x,
    required double y,
    bool painted = false,
  }) {
    return _db.transaction(() async {
      final partId = await _parts.ensurePart(
        kitId,
        partReference,
        sprueName: sprue,
      );
      final placementId = await placePart(
        stepId: stepId,
        pageId: pageId,
        partId: partId,
        x: x,
        y: y,
      );
      if (swatchId != null) {
        await addColour(placementId, swatchId, painted: painted);
      }
      return placementId;
    });
  }

  /// Places the declared part [partId] at a point of a page of a step; a
  /// part already placed there keeps its placement (and point). Returns the
  /// placement's id.
  Future<int> placePart({
    required int stepId,
    required int pageId,
    required int partId,
    required double x,
    required double y,
  }) {
    return _db.transaction(() async {
      final existing = await _placementOf(stepId, pageId, partId);
      return existing?.id ??
          await _db
              .into(_db.placements)
              .insert(
                PlacementsCompanion.insert(
                  stepId: stepId,
                  partId: partId,
                  pageId: pageId,
                  x: x,
                  y: y,
                ),
              );
    });
  }

  Future<Placement?> _placementOf(int stepId, int pageId, int partId) =>
      (_db.select(_db.placements)
            ..where(
              (p) =>
                  p.stepId.equals(stepId) &
                  p.pageId.equals(pageId) &
                  p.partId.equals(partId),
            )
            ..limit(1))
          .getSingleOrNull();

  /// Gives a placed part one more colour (nothing if it has it already).
  Future<void> addColour(
    int placementId,
    int swatchId, {
    bool painted = false,
    int? paintAfterStepId,
  }) {
    return _db
        .into(_db.placementColours)
        .insert(
          PlacementColoursCompanion.insert(
            placementId: placementId,
            swatchId: swatchId,
            isPainted: Value(painted),
            paintAfterStepId: Value(paintAfterStepId),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// Sets the colours of a placed part: colours kept keep their painted
  /// state, new ones are unpainted. When given, [paintAfter] says when each
  /// colour is painted (swatch id → step id; missing or null: before
  /// assembly); otherwise colours kept keep theirs and new ones are
  /// painted before.
  Future<void> setColours(
    int placementId,
    Set<int> swatchIds, {
    Map<int, int?>? paintAfter,
  }) {
    return _db.transaction(() async {
      await (_db.delete(_db.placementColours)..where(
            (c) =>
                c.placementId.equals(placementId) &
                c.swatchId.isNotIn(swatchIds.toList()),
          ))
          .go();
      for (final id in swatchIds) {
        await addColour(placementId, id, paintAfterStepId: paintAfter?[id]);
        if (paintAfter != null) {
          await (_db.update(_db.placementColours)..where(
                (c) =>
                    c.placementId.equals(placementId) & c.swatchId.equals(id),
              ))
              .write(
                PlacementColoursCompanion(
                  paintAfterStepId: Value(paintAfter[id]),
                ),
              );
        }
      }
    });
  }

  /// When a colour mark is painted (ergonomics lot 6): null = before
  /// assembly, a step id = after that step is assembled.
  Future<void> setMarkPaintAfter(int markId, int? stepId) =>
      (_db.update(_db.colourMarks)..where((m) => m.id.equals(markId))).write(
        ColourMarksCompanion(paintAfterStepId: Value(stepId)),
      );

  /// "Toute l'étape après montage" (ergonomics lot 6): with [after], every
  /// colour and mark of the step painted before assembly becomes painted
  /// after the step (those carried to a later step keep it); otherwise all
  /// go back to before. Returns the values replaced, for
  /// [restorePaintAfter].
  Future<PaintAfterSnapshot> setStepPaintAfter(int stepId, bool after) {
    return _db.transaction(() async {
      final colours =
          await (_db.select(_db.placementColours).join([
                innerJoin(
                  _db.placements,
                  _db.placements.id.equalsExp(_db.placementColours.placementId),
                ),
              ])..where(_db.placements.stepId.equals(stepId)))
              .map((row) => row.readTable(_db.placementColours))
              .get();
      final marks = await (_db.select(
        _db.colourMarks,
      )..where((m) => m.stepId.equals(stepId))).get();
      final snapshot = (
        colours: {for (final c in colours) c.id: c.paintAfterStepId},
        marks: {for (final m in marks) m.id: m.paintAfterStepId},
      );
      final colourIds = [
        for (final c in colours)
          if (!after || c.paintAfterStepId == null) c.id,
      ];
      final markIds = [
        for (final m in marks)
          if (!after || m.paintAfterStepId == null) m.id,
      ];
      final value = Value(after ? stepId : null);
      await (_db.update(_db.placementColours)
            ..where((c) => c.id.isIn(colourIds)))
          .write(PlacementColoursCompanion(paintAfterStepId: value));
      await (_db.update(_db.colourMarks)..where((m) => m.id.isIn(markIds)))
          .write(ColourMarksCompanion(paintAfterStepId: value));
      return snapshot;
    });
  }

  /// Paints these placed colours after [stepId] is assembled (lot 17c). A
  /// mark of their colour follows its part: nothing to change on it.
  Future<PaintAfterSnapshot> setColoursPaintAfter(
    Set<int> colourIds,
    int stepId,
  ) {
    return _db.transaction(() async {
      final colours = await (_db.select(
        _db.placementColours,
      )..where((c) => c.id.isIn(colourIds))).get();
      await (_db.update(_db.placementColours)
            ..where((c) => c.id.isIn(colourIds)))
          .write(PlacementColoursCompanion(paintAfterStepId: Value(stepId)));
      return (
        colours: {for (final c in colours) c.id: c.paintAfterStepId},
        marks: const <int, int?>{},
      );
    });
  }

  /// Puts back what [setStepPaintAfter] or [setColoursPaintAfter] replaced
  /// (undo).
  Future<void> restorePaintAfter(PaintAfterSnapshot snapshot) {
    return _db.transaction(() async {
      for (final MapEntry(:key, :value) in snapshot.colours.entries) {
        await (_db.update(_db.placementColours)..where((c) => c.id.equals(key)))
            .write(PlacementColoursCompanion(paintAfterStepId: Value(value)));
      }
      for (final MapEntry(:key, :value) in snapshot.marks.entries) {
        await (_db.update(_db.colourMarks)..where((m) => m.id.equals(key)))
            .write(ColourMarksCompanion(paintAfterStepId: Value(value)));
      }
    });
  }

  /// Puts a placed part on another part. When that part is already placed
  /// on the same page of the step, the colours join it.
  Future<void> changePart(
    int kitId,
    Placement placement,
    String partReference, {
    String? sprue,
  }) {
    return _db.transaction(() async {
      final partId = await _parts.ensurePart(
        kitId,
        partReference,
        sprueName: sprue,
      );
      if (partId == placement.partId) return;
      final other = await _placementOf(
        placement.stepId,
        placement.pageId,
        partId,
      );
      if (other == null) {
        await (_db.update(_db.placements)
              ..where((p) => p.id.equals(placement.id)))
            .write(PlacementsCompanion(partId: Value(partId)));
        return;
      }
      for (final c in await _coloursOf(placement.id)) {
        await addColour(
          other.id,
          c.swatchId,
          painted: c.isPainted,
          paintAfterStepId: c.paintAfterStepId,
        );
      }
      // The references printed where this one stood belong to the other
      // part: they become its own.
      await (_db.update(_db.placementLabels)
            ..where((l) => l.placementId.equals(placement.id)))
          .write(PlacementLabelsCompanion(placementId: Value(other.id)));
      await _db
          .into(_db.placementLabels)
          .insert(
            PlacementLabelsCompanion.insert(
              placementId: other.id,
              x: placement.x,
              y: placement.y,
              labelLeft: Value(placement.labelLeft),
              labelTop: Value(placement.labelTop),
              labelWidth: Value(placement.labelWidth),
              labelHeight: Value(placement.labelHeight),
            ),
          );
      await deletePlacement(placement.id);
    });
  }

  Future<List<PlacementColour>> _coloursOf(int placementId) => (_db.select(
    _db.placementColours,
  )..where((c) => c.placementId.equals(placementId))).get();

  /// Changes one colour of a placed part; a colour it has already is not
  /// doubled (this one goes).
  Future<void> changeColour(PlacedSwatch placed, int swatchId) {
    return _db.transaction(() async {
      if (swatchId == placed.swatchId) return;
      final same = (await _coloursOf(placed.placement.id))
          .where((c) => c.swatchId == swatchId);
      if (same.isNotEmpty) {
        await _deleteColour(placed.id);
      } else {
        await (_db.update(_db.placementColours)
              ..where((c) => c.id.equals(placed.id)))
            .write(PlacementColoursCompanion(swatchId: Value(swatchId)));
      }
    });
  }

  /// Ticks (or unticks) colours as painted ([PlacedSwatch.id]), those of a
  /// variant's touch-up too.
  Future<void> setPainted(Iterable<int> colourIds, bool painted) =>
      setPaintedColours(_db, colourIds, painted);

  /// Ticks (or unticks) colour marks without a part as painted (lot 17b).
  Future<void> setMarksPainted(Iterable<int> markIds, bool painted) =>
      (_db.update(_db.colourMarks)..where((m) => m.id.isIn(markIds))).write(
        ColourMarksCompanion(isPainted: Value(painted)),
      );

  /// Moves a placed part on its page.
  /// Moves a placed part to a new point; its reference's box is found
  /// again ([boxLabel]).
  Future<void> movePlacement(int placementId, double x, double y) {
    return (_db.update(
      _db.placements,
    )..where((p) => p.id.equals(placementId))).write(
      PlacementsCompanion(
        x: Value(x),
        y: Value(y),
        labelLeft: const Value(null),
        labelTop: const Value(null),
        labelWidth: const Value(null),
        labelHeight: const Value(null),
      ),
    );
  }

  /// Finds the box of the printed reference at a placement's point, in the
  /// page image (background isolate), and keeps it unless the part moved
  /// meanwhile. Returns the box; null when none was found.
  Future<LabelBox?> boxLabel(int placementId, PhotoStore store) async {
    final placement = await (_db.select(
      _db.placements,
    )..where((p) => p.id.equals(placementId))).getSingleOrNull();
    if (placement == null) return null;
    final (x, y) = (placement.x, placement.y);
    final box = await _findBox(placement.pageId, x, y, store);
    await setLabelBox(placementId, box, x: x, y: y);
    return box;
  }

  /// Adds one more printed reference of a placed part, at point [x], [y],
  /// and finds its box. Returns the label's id and its box.
  Future<(int, LabelBox?)> addLabel(
    int placementId,
    double x,
    double y,
    PhotoStore store,
  ) async {
    final placement = await (_db.select(
      _db.placements,
    )..where((p) => p.id.equals(placementId))).getSingle();
    final id = await _db
        .into(_db.placementLabels)
        .insert(
          PlacementLabelsCompanion.insert(placementId: placementId, x: x, y: y),
        );
    final box = await _findBox(placement.pageId, x, y, store);
    await (_db.update(
      _db.placementLabels,
    )..where((l) => l.id.equals(id))).write(
      PlacementLabelsCompanion(
        labelLeft: Value(box?.left),
        labelTop: Value(box?.top),
        labelWidth: Value(box?.width),
        labelHeight: Value(box?.height),
      ),
    );
    return (id, box);
  }

  Future<void> deleteLabel(int labelId) => (_db.delete(
    _db.placementLabels,
  )..where((l) => l.id.equals(labelId))).go();

  /// Puts back a printed reference removed (undo), on [placementId].
  Future<void> restoreLabel(PlacementLabel label, int placementId) => _db
      .into(_db.placementLabels)
      .insert(
        label
            .toCompanion(true)
            .copyWith(
              id: const Value.absent(),
              placementId: Value(placementId),
            ),
      );

  Future<LabelBox?> _findBox(
    int pageId,
    double x,
    double y,
    PhotoStore store,
  ) async {
    final page = await (_db.select(
      _db.manualPages,
    )..where((p) => p.id.equals(pageId))).getSingleOrNull();
    if (page == null) return null;
    final file = store.fileOf(page.imagePath);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return Isolate.run(() => findLabelBoxInImage(bytes, x, y));
  }

  /// Sets the box of a placement's printed reference, if it is still at
  /// point [x], [y] when given.
  Future<void> setLabelBox(
    int placementId,
    LabelBox? box, {
    double? x,
    double? y,
  }) {
    return (_db.update(_db.placements)..where(
          (p) =>
              p.id.equals(placementId) &
              (x == null ? const Constant(true) : p.x.equals(x)) &
              (y == null ? const Constant(true) : p.y.equals(y)),
        ))
        .write(
          PlacementsCompanion(
            labelLeft: Value(box?.left),
            labelTop: Value(box?.top),
            labelWidth: Value(box?.width),
            labelHeight: Value(box?.height),
          ),
        );
  }

  /// Removes one colour of a placed part; the placement goes with its last
  /// colour. The part stays declared.
  Future<void> removeColour(PlacedSwatch placed) {
    return _db.transaction(() async {
      await _deleteColour(placed.id);
      if ((await _coloursOf(placed.placement.id)).isEmpty) {
        await deletePlacement(placed.placement.id);
      }
    });
  }

  Future<void> _deleteColour(int colourId) => (_db.delete(
    _db.placementColours,
  )..where((c) => c.id.equals(colourId))).go();

  /// Removes a placed part and its colours; the part stays declared.
  Future<void> deletePlacement(int placementId) =>
      (_db.delete(_db.placements)..where((p) => p.id.equals(placementId))).go();

  /// Boxes a colour marker printed on a page of a step (fractions 0 to 1).
  Future<int> addColourMark({
    required int stepId,
    required int pageId,
    required int swatchId,
    required double left,
    required double top,
    required double width,
    required double height,
  }) {
    return _db
        .into(_db.colourMarks)
        .insert(
          ColourMarksCompanion.insert(
            stepId: stepId,
            pageId: pageId,
            swatchId: swatchId,
            left: left,
            top: top,
            width: width,
            height: height,
          ),
        );
  }

  /// Changes the colour or the box of a colour mark.
  Future<void> updateColourMark(
    int markId, {
    int? swatchId,
    ({double left, double top, double width, double height})? box,
  }) {
    return (_db.update(
      _db.colourMarks,
    )..where((m) => m.id.equals(markId))).write(
      ColourMarksCompanion(
        swatchId: Value.absentIfNull(swatchId),
        left: Value.absentIfNull(box?.left),
        top: Value.absentIfNull(box?.top),
        width: Value.absentIfNull(box?.width),
        height: Value.absentIfNull(box?.height),
      ),
    );
  }

  Future<void> deleteColourMark(int markId) =>
      (_db.delete(_db.colourMarks)..where((m) => m.id.equals(markId))).go();
}

final placementRepositoryProvider = Provider<PlacementRepository>(
  (ref) => PlacementRepository(ref.watch(databaseProvider)),
);

/// The placed parts of a kit, with their colours.
final placedPartsProvider = StreamProvider.family<List<PlacedPart>, int>(
  (ref, kitId) =>
      ref.watch(placementRepositoryProvider).watchPlacedParts(kitId),
);

/// Every colour placed on a kit's parts (one entry per colour).
final placementsProvider = StreamProvider.family<List<PlacedSwatch>, int>(
  (ref, kitId) => ref.watch(placementRepositoryProvider).watchPlacements(kitId),
);

/// The colour marks of a kit.
final colourMarksProvider = StreamProvider.family<List<ColourMark>, int>(
  (ref, kitId) =>
      ref.watch(placementRepositoryProvider).watchColourMarks(kitId),
);
