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

  /// Its colours left are painted after the assembly of a step not
  /// finished yet: « après l'étape N » (ergonomics lot 8).
  afterStep,

  /// No colour placed on it (a part of a declared sprue).
  none,
}

/// One part and the colours placed on it (only the filtered colour, when a
/// filter is set).
class PartProgress {
  PartProgress(
    this.reference,
    this.placements, {
    required Set<int> dueNow,
    Map<int, int> waiting = const {},
  }) : state = _stateOf(placements, dueNow, waiting),
       waitingFor = _waitingFor(placements, waiting);

  final String reference;
  final List<PlacedSwatch> placements;
  final PartState state;

  /// For [PartState.afterStep]: the number of the first step to finish
  /// before its colours can be painted.
  final int? waitingFor;

  int get painted => placements.where((p) => p.isPainted).length;
  int get total => placements.length;

  /// [dueNow]: ids of the colours to paint before assembling the current
  /// step ([KitProgress.dueOnArrival]). [waiting]: colours painted after a
  /// step not finished, with that step's number.
  static PartState _stateOf(
    List<PlacedSwatch> placements,
    Set<int> dueNow,
    Map<int, int> waiting,
  ) {
    if (placements.isEmpty) return PartState.none;
    final painted = placements.where((p) => p.isPainted).length;
    if (painted == placements.length) return PartState.painted;
    if (placements.any((p) => dueNow.contains(p.id))) {
      return PartState.blocking;
    }
    if (painted > 0) return PartState.partial;
    return placements.every((p) => waiting.containsKey(p.id))
        ? PartState.afterStep
        : PartState.later;
  }

  static int? _waitingFor(
    List<PlacedSwatch> placements,
    Map<int, int> waiting,
  ) {
    final numbers = [
      for (final p in placements)
        if (!p.isPainted) ?waiting[p.id],
    ]..sort();
    return numbers.firstOrNull;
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
           if (swatchId == null || p.swatchId == swatchId) p,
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

  /// Colours due before assembling the current step: blocking.
  late final Set<int> _dueNow = {
    if (progress.current case final step?)
      for (final p in progress.dueOnArrival(step.step.id)) p.id,
  };

  /// Colours painted after a step not finished yet, with its number.
  late final Map<int, int> _waiting = {
    for (final p in _placements)
      if (!p.isPainted && !progress.isAvailable(p))
        if (progress.paintAfterOf(p) case final after?)
          p.id: progress.numberOf(after),
  };

  /// Placed parts, in reading order.
  late final List<PartProgress> parts = _partsOf(_placements);

  List<PartProgress> _partsOf(Iterable<PlacedSwatch> placements) {
    final byPart = <String, List<PlacedSwatch>>{};
    for (final p in placements) {
      byPart.putIfAbsent(p.partLabel, () => []).add(p);
    }
    final list = [
      for (final MapEntry(:key, :value) in byPart.entries)
        PartProgress(key, value, dueNow: _dueNow, waiting: _waiting),
    ];
    return list
      ..sort((a, b) => comparePartReferences(a.reference, b.reference));
  }

  /// Declared sprues with their parts (those without a colour too, unless
  /// a colour filter is set), then parts with no sprue.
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
                  PartProgress(d.reference, const [], dueNow: _dueNow),
            ];
      all.sort((a, b) => comparePartReferences(a.reference, b.reference));
      if (all.isNotEmpty) {
        groups.add(
          PartGroup(title: sprueTitle(sprue.name), sprue: sprue, parts: all),
        );
      }
    }
    final rest = [
      for (final p in parts)
        if (!used.contains(p.reference)) p,
    ];
    if (swatchId == null) {
      for (final d in declared) {
        if (d.sprueId == null && !placed.containsKey(d.reference)) {
          rest.add(PartProgress(d.reference, const [], dueNow: _dueNow));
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
    return groups;
  }

  /// The sprue of a placed part.
  static int? _sprueOf(PartProgress part) =>
      part.placements.firstOrNull?.part.sprueId;

  /// Each colour in use with its parts (state for that colour only).
  List<ColourParts> get byColour => [
    for (final swatch in swatches)
      if (swatchId == null || swatch.id == swatchId)
        if (_partsOf(_placements.where((p) => p.swatchId == swatch.id))
            case final list when list.isNotEmpty)
          ColourParts(swatch, list),
  ];

  /// Step numbers a part's colours belong to, in order.
  List<int> stepsOf(PartProgress part) =>
      {for (final p in part.placements) progress.numberOf(p.placement.stepId)}
          .toList()
        ..sort();
}
