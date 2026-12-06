/// Painted parts of a kit (screen 8), by sprue, by colour or as a list,
/// computed from the placements. Nothing here is stored.
library;

import '../../core/database/app_database.dart' show Part, PaletteSwatch, Sprue;
import '../placements/placement_repository.dart';
import 'kit_progress.dart';

/// Where a part stands, most urgent first after "painted".
enum PartState {
  /// Every colour placed on it is painted.
  painted,

  /// A colour of the current step is not painted yet.
  blocking,

  /// Some of its colours are painted, not all.
  partial,

  /// Its colours are for later steps.
  later,

  /// No colour placed on it (a part of a declared sprue).
  none,
}

/// One part and the colours placed on it (only the filtered colour, when a
/// filter is set).
class PartProgress {
  PartProgress(this.reference, this.placements, {required int? currentStepId})
    : state = _stateOf(placements, currentStepId);

  final String reference;
  final List<PlacedSwatch> placements;
  final PartState state;

  int get painted => placements.where((p) => p.placement.isPainted).length;
  int get total => placements.length;

  static PartState _stateOf(List<PlacedSwatch> placements, int? currentId) {
    if (placements.isEmpty) return PartState.none;
    final painted = placements.where((p) => p.placement.isPainted).length;
    if (painted == placements.length) return PartState.painted;
    if (placements.any(
      (p) => !p.placement.isPainted && p.placement.stepId == currentId,
    )) {
      return PartState.blocking;
    }
    return painted > 0 ? PartState.partial : PartState.later;
  }
}

/// Parts of one sprue, or of references outside the declared sprues.
class PartGroup {
  const PartGroup({required this.title, required this.parts, this.sprue});

  final String title;

  /// The declared sprue; null for an undeclared letter or "Autres pièces".
  final Sprue? sprue;
  final List<PartProgress> parts;

  /// Parts with a colour placed, and those of them fully painted.
  int get toPaint => parts.where((p) => p.state != PartState.none).length;
  int get painted => parts.where((p) => p.state == PartState.painted).length;
}

/// Parts of one palette colour.
class ColourParts {
  const ColourParts(this.swatch, this.parts);

  final PaletteSwatch swatch;
  final List<PartProgress> parts;

  int get painted => parts.where((p) => p.state == PartState.painted).length;
}

class PaintedParts {
  PaintedParts({
    required this.progress,
    required List<PlacedSwatch> placements,
    required this.sprues,
    required this.swatches,
    this.declared = const [],
    this.swatchId,
  }) : _placements = [
         for (final p in placements)
           if (swatchId == null || p.placement.swatchId == swatchId) p,
       ];

  final KitProgress progress;
  final List<Sprue> sprues;

  /// The kit's declared parts: those without a colour are listed in their
  /// sprue too (no colour filter).
  final List<Part> declared;

  /// Palette colours in use, by number.
  final List<PaletteSwatch> swatches;

  /// Colour filter; null shows every colour.
  final int? swatchId;
  final List<PlacedSwatch> _placements;

  int? get _currentId => progress.current?.step.id;

  /// Placed parts, in reading order.
  late final List<PartProgress> parts = _partsOf(_placements);

  List<PartProgress> _partsOf(Iterable<PlacedSwatch> placements) {
    final byPart = <String, List<PlacedSwatch>>{};
    for (final p in placements) {
      // Colours with no part: one line per step.
      final key =
          p.part?.reference ??
          'Sans pièce · étape ${progress.numberOf(p.placement.stepId)}';
      byPart.putIfAbsent(key, () => []).add(p);
    }
    final list = [
      for (final MapEntry(:key, :value) in byPart.entries)
        PartProgress(key, value, currentStepId: _currentId),
    ];
    return list
      ..sort((a, b) => comparePartReferences(a.reference, b.reference));
  }

  /// Declared sprues with their parts (those without a colour too, unless
  /// a colour filter is set), then parts with no sprue, then colours with
  /// no part.
  List<PartGroup> get bySprue {
    final placed = {for (final p in parts) p.reference: p};
    final groups = <PartGroup>[];
    final used = <String>{};
    for (final sprue in sprues) {
      final own = [
        for (final p in parts)
          if (_sprueOf(p) == sprue.id) p,
      ];
      used.addAll(own.map((p) => p.reference));
      final all = swatchId != null
          ? own
          : [
              ...own,
              for (final d in declared)
                if (d.sprueId == sprue.id && !placed.containsKey(d.reference))
                  PartProgress(
                    d.reference,
                    const [],
                    currentStepId: _currentId,
                  ),
            ];
      all.sort((a, b) => comparePartReferences(a.reference, b.reference));
      if (all.isNotEmpty) {
        groups.add(
          PartGroup(title: sprueTitle(sprue.name), sprue: sprue, parts: all),
        );
      }
    }
    final rest = <PartProgress>[];
    final free = <PartProgress>[];
    for (final p in parts) {
      if (used.contains(p.reference)) continue;
      (p.placements.firstOrNull?.part == null ? free : rest).add(p);
    }
    if (swatchId == null) {
      for (final d in declared) {
        if (d.sprueId == null && !placed.containsKey(d.reference)) {
          rest.add(
            PartProgress(d.reference, const [], currentStepId: _currentId),
          );
        }
      }
      rest.sort((a, b) => comparePartReferences(a.reference, b.reference));
    }
    if (rest.isNotEmpty) {
      groups.add(
        PartGroup(
          title: groups.isEmpty ? 'Pièces' : 'Autres pièces',
          parts: rest,
        ),
      );
    }
    if (free.isNotEmpty) {
      groups.add(PartGroup(title: 'Sans pièce', parts: free));
    }
    return groups;
  }

  /// The sprue of a placed part.
  static int? _sprueOf(PartProgress part) =>
      part.placements.firstOrNull?.part?.sprueId;

  /// Each colour in use with its parts (state for that colour only).
  List<ColourParts> get byColour => [
    for (final swatch in swatches)
      if (swatchId == null || swatch.id == swatchId)
        if (_partsOf(
              _placements.where((p) => p.placement.swatchId == swatch.id),
            )
            case final list when list.isNotEmpty)
          ColourParts(swatch, list),
  ];

  /// Step numbers a part's colours belong to, in order.
  List<int> stepsOf(PartProgress part) =>
      {for (final p in part.placements) progress.numberOf(p.placement.stepId)}
          .toList()
        ..sort();
}
