/// What a variant stores (brick 9, docs/specs_variantes.md §5) and how the
/// kit's colours read in it. Pure: nothing here touches the database.
///
/// The screens know colours by the id of a palette colour. A colour of a
/// variant's own is shown as a [VariantSwatch], whose id is the negative of
/// its row: the two never meet, and every screen works with both.
library;

import 'package:flutter/foundation.dart' show setEquals;

import '../../core/database/app_database.dart';
import '../placements/decal_repository.dart' show PlacedDecal;
import '../placements/placement_repository.dart' show PlacedPart;

/// A variant and all its differences from the original.
class VariantData {
  const VariantData({
    required this.variant,
    this.colours = const [],
    this.targets = const [],
    this.placements = const [],
    this.placementColours = const [],
    this.markTargets = const [],
    this.hiddenDecals = const {},
  });

  final SchemeVariant variant;
  final List<VariantColour> colours;
  final List<VariantSwatchTarget> targets;
  final List<VariantPlacement> placements;

  /// Of every one of [placements], in the order given.
  final List<VariantPlacementColour> placementColours;
  final List<VariantMarkTarget> markTargets;

  /// Decal placements of the original not laid in the variant.
  final Set<int> hiddenDecals;

  int get id => variant.id;

  VariantPlacement? overrideOf(int placementId) =>
      placements.where((p) => p.placementId == placementId).firstOrNull;

  List<VariantPlacementColour> coloursOf(VariantPlacement placement) => [
    for (final c in placementColours)
      if (c.variantPlacementId == placement.id) c,
  ];
}

/// « 3,7 » of `VariantPlacements.originalColours`.
Set<int> parseSwatchIds(String text) => {
  for (final id in text.split(','))
    if (id.isNotEmpty) int.parse(id),
};

/// Id under which the screens know a colour of a variant or, without one,
/// of the original.
int shownColourId({int? colourId, int? swatchId}) =>
    colourId != null ? -colourId : swatchId!;

/// A colour of a variant's own, in the shape of a palette colour: what it
/// asks for is its manual paint, the pot chosen its paint.
class VariantSwatch extends PaletteSwatch {
  VariantSwatch(this.colour, PaletteSwatch? from, SchemeVariant variant)
    : shownLabel = '${from?.number ?? 'V'}${colour.suffix}',
      super(
        id: -colour.id,
        kitId: variant.kitId,
        // Those added by a touch-up come last.
        number: from?.number ?? _addedNumber + colour.sortOrder,
        manualCode: colour.manualCode ?? '',
        scheme: variant.baseScheme,
        manualPaintId: colour.paintId,
        paintId: colour.potPaintId,
        addedForDecal: false,
      );

  static const _addedNumber = 1 << 20;

  final VariantColour colour;

  /// « 5a », « V1 ».
  final String shownLabel;
}

extension SwatchLabel on PaletteSwatch {
  /// What its dot says: « 5 », « 5a » or « V1 ».
  String get label => switch (this) {
    VariantSwatch(:final shownLabel) => shownLabel,
    _ => '$number',
  };
}

/// Palette order: 5, 5a, 6, then V1.
int compareSwatches(PaletteSwatch a, PaletteSwatch b) {
  final byNumber = a.number.compareTo(b.number);
  return byNumber != 0 ? byNumber : a.label.compareTo(b.label);
}

/// The colours of a kit's placements, marks and decals as one scheme shows
/// them: [data] is the variant, null for the original.
///
/// A placement reads: its touch-up in the variant, else each colour of the
/// original through the matching, else the original. « Peinte » belongs to
/// the part: once all its colours are ticked in one scheme, it shows
/// painted in every other ([variants] gives them).
class SchemeColours {
  SchemeColours({
    required List<PaletteSwatch> swatches,
    this.data,
    this.variants = const [],
  }) : swatches = [
         ...swatches,
         if (data != null)
           for (final c in data.colours)
             VariantSwatch(
               c,
               swatches.where((s) => s.id == c.fromSwatchId).firstOrNull,
               data.variant,
             ),
       ];

  final VariantData? data;
  final List<VariantData> variants;

  /// Every colour of the original, then those of the variant.
  final List<PaletteSwatch> swatches;

  late final Map<int, List<int>> _targets = () {
    final map = <int, List<int>>{};
    for (final t in data?.targets ?? const <VariantSwatchTarget>[]) {
      final id = shownColourId(
        colourId: t.targetColourId,
        swatchId: t.targetSwatchId,
      );
      final list = map.putIfAbsent(t.swatchId, () => []);
      if (!list.contains(id)) list.add(id);
    }
    return map;
  }();

  /// What a colour of the original becomes: itself when unchanged, several
  /// colours when its parts are to be shared out (« blanc → rouge + bleu »).
  List<int> targetsOf(int swatchId) => _targets[swatchId] ?? [swatchId];

  bool isSplit(int swatchId) => targetsOf(swatchId).length > 1;

  bool isReplaced(int swatchId) => _targets.containsKey(swatchId);

  /// Colours that the touch-ups use, whatever the matching says.
  late final Set<int> retouchColours = {
    for (final c in data?.placementColours ?? const <VariantPlacementColour>[])
      shownColourId(colourId: c.colourId, swatchId: c.swatchId),
    for (final m in data?.markTargets ?? const <VariantMarkTarget>[])
      shownColourId(colourId: m.colourId, swatchId: m.swatchId),
  };

  /// Colours touched up by hand, not only shared out.
  bool isRetouched(int placementId) =>
      data?.overrideOf(placementId)?.origin == VariantPlacementOrigin.edit;

  /// « À répartir »: a colour of the part ([placed], as in the original)
  /// becomes several and none was chosen for it yet.
  bool isToShare(PlacedPart placed) =>
      data != null &&
      data!.overrideOf(placed.placement.id) == null &&
      placed.colours.any((c) => isSplit(c.swatchId));

  /// « À vérifier »: the original's colours of the part changed since its
  /// own were set, or one of its own is gone.
  bool isToCheck(PlacedPart placed) {
    final own = data?.overrideOf(placed.placement.id);
    if (own == null) return false;
    final known = own.originalColours;
    final now = {for (final c in placed.colours) c.swatchId};
    return (known != null && !setEquals(parseSwatchIds(known), now)) ||
        (own.colourCount != null &&
            own.colourCount != data!.coloursOf(own).length);
  }

  /// « À répartir » for a mark no part of its step explains; a mark next to
  /// parts of its colour follows them.
  bool isMarkToShare(ColourMark mark, List<PlacedPart> placed) =>
      isSplit(mark.swatchId) &&
      _markTarget(mark) == null &&
      _partsOfMark(mark, placed).isEmpty;

  /// A mark whose colour is chosen by itself, chosen already or not.
  bool isLooseMark(ColourMark mark, List<PlacedPart> placed) =>
      isSplit(mark.swatchId) && _partsOfMark(mark, placed).isEmpty;

  int? _markTarget(ColourMark mark) =>
      switch (data?.markTargets.where((t) => t.markId == mark.id).firstOrNull) {
        final t? => shownColourId(colourId: t.colourId, swatchId: t.swatchId),
        null => null,
      };

  static List<PlacedPart> _partsOfMark(
    ColourMark mark,
    List<PlacedPart> placed,
  ) => [
    for (final p in placed)
      if (p.placement.stepId == mark.stepId &&
          p.colours.any((c) => c.swatchId == mark.swatchId))
        p,
  ];

  /// The parts with the colours of this scheme. The id of a colour set by a
  /// touch-up is the negative of its row (`setPaintedColours`). A part to
  /// share out has every colour possible, under the same id: all are needed
  /// until Eric chooses.
  List<PlacedPart> partsOf(List<PlacedPart> placed) => variants.isEmpty
      ? placed
      : [
          for (final p in placed)
            PlacedPart(
              p.placement,
              p.part,
              _coloursOf(p),
              labels: p.labels,
              retouched: isRetouched(p.placement.id),
              unsettled: {
                if (isToShare(p))
                  for (final c in p.colours)
                    if (isSplit(c.swatchId)) ...targetsOf(c.swatchId),
              },
              toCheck: isToCheck(p),
            ),
        ];

  List<PlacementColour> _coloursOf(PlacedPart placed) {
    final id = placed.placement.id;
    bool complete(Iterable<bool> painted) =>
        painted.isNotEmpty && painted.every((p) => p);
    final own = data?.overrideOf(id);
    final doneElsewhere =
        (own != null && complete(placed.colours.map((c) => c.isPainted))) ||
        variants.any((v) {
          final other = v.id == data?.id ? null : v.overrideOf(id);
          return other != null &&
              complete(v.coloursOf(other).map((c) => c.isPainted));
        });
    if (own != null) {
      return [
        for (final c in data!.coloursOf(own))
          PlacementColour(
            id: -c.id,
            placementId: id,
            swatchId: shownColourId(colourId: c.colourId, swatchId: c.swatchId),
            isPainted: c.isPainted || doneElsewhere,
            paintAfterStepId: c.paintAfterStepId,
          ),
      ];
    }
    // Two colours may become the same one: painted once.
    final byTarget = <int, List<PlacementColour>>{};
    for (final c in placed.colours) {
      for (final target in targetsOf(c.swatchId)) {
        byTarget.putIfAbsent(target, () => []).add(c);
      }
    }
    return [
      for (final MapEntry(:key, :value) in byTarget.entries)
        value.first.copyWith(
          swatchId: key,
          isPainted: doneElsewhere || value.every((c) => c.isPainted),
        ),
    ];
  }

  /// The marks in the colours of this scheme, [placed] being the parts as
  /// in the original. A mark whose colour becomes several comes once per
  /// colour: its own once chosen, else those of the parts it goes with,
  /// else all of them.
  List<ColourMark> marksOf(List<ColourMark> marks, List<PlacedPart> placed) =>
      data == null
      ? marks
      : [
          for (final m in marks)
            for (final id in _coloursOfMark(m, placed))
              m.copyWith(swatchId: id),
        ];

  Iterable<int> _coloursOfMark(ColourMark mark, List<PlacedPart> placed) {
    final targets = targetsOf(mark.swatchId);
    if (targets.length == 1) return targets;
    if (_markTarget(mark) case final own?) return [own];
    final chosen = <int>{};
    for (final p in _partsOfMark(mark, placed)) {
      final own = data!.overrideOf(p.placement.id);
      if (own == null) return targets;
      chosen.addAll([
        for (final c in data!.coloursOf(own))
          shownColourId(colourId: c.colourId, swatchId: c.swatchId),
      ]);
    }
    final kept = targets.where(chosen.contains);
    return kept.isEmpty ? targets : kept;
  }

  /// Whether a decal belongs to this scheme: not one laid for another
  /// variant, nor of a sheet kept for one (the A/B/C scheme is checked by
  /// the screens).
  bool isOwnDecal(PlacedDecal decal) {
    final owner = decal.placement.variantId ?? decal.sheet.variantId;
    return owner == null || owner == data?.id;
  }

  /// « Ne pas poser »: the decal, or the one its marker is linked to.
  bool isHiddenDecal(PlacedDecal decal) {
    final hidden = data?.hiddenDecals ?? const <int>{};
    return hidden.contains(decal.id) || hidden.contains(decal.linkedTo);
  }

  /// The decals laid in this scheme.
  List<PlacedDecal> decalsOf(List<PlacedDecal> decals) => [
    for (final d in decals)
      if (isOwnDecal(d) && !isHiddenDecal(d)) d,
  ];
}
