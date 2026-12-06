/// Progress of a kit on the workbench, computed from its steps and
/// placements (spec: "Reprise à l'établi"). Nothing here is stored.
library;

import '../../core/database/app_database.dart' show PaletteSwatch;
import '../placements/placement_repository.dart';
import '../steps/step_repository.dart';

/// Placements of one colour, to paint together.
class ColourGroup {
  const ColourGroup(this.swatch, this.placements);

  final PaletteSwatch swatch;
  final List<PlacedSwatch> placements;

  /// Part references in reading order, once each (« sans pièce » last).
  List<String> get parts => [
    ...{
      for (final p in placements)
        if (p.part case final part?) part.reference,
    }.toList()..sort(comparePartReferences),
    if (placements.any((p) => p.part == null)) 'sans pièce',
  ];
}

/// Painted and placed colours of one swatch.
typedef SwatchCount = ({PaletteSwatch swatch, int painted, int total});

class KitProgress {
  KitProgress({
    required this.steps,
    required this._placements,
    required List<PaletteSwatch> swatches,
  }) : _swatches = {for (final s in swatches) s.id: s};

  final List<StepWithZones> steps;
  final List<PlacedSwatch> _placements;
  final Map<int, PaletteSwatch> _swatches;

  late final Map<int, int> _stepNumbers = {
    for (final s in steps) s.step.id: s.step.number,
  };

  int numberOf(int stepId) => _stepNumbers[stepId] ?? 0;

  int get doneCount => steps.where((s) => s.step.isDone).length;

  /// The step to work on: the first one not finished; null when all are.
  StepWithZones? get current => steps.where((s) => !s.step.isDone).firstOrNull;

  /// The step to work on and the one after it (the colours to have now).
  List<StepWithZones> get currentAndNext {
    final current = this.current;
    if (current == null) return const [];
    final index = steps.indexOf(current);
    return steps.sublist(index, (index + 2).clamp(0, steps.length));
  }

  /// Number of the first step where colour [swatchId] is placed; null when
  /// it is placed nowhere yet.
  int? firstStepOf(int swatchId) {
    int? first;
    for (final p in _placements) {
      if (p.placement.swatchId != swatchId) continue;
      final number = numberOf(p.placement.stepId);
      if (first == null || number < first) first = number;
    }
    return first;
  }

  /// Swatch ids placed on [stepId].
  Set<int> swatchesOn(int stepId) => {
    for (final p in _placements)
      if (p.placement.stepId == stepId) p.placement.swatchId,
  };

  int get paintedCount =>
      _placements.where((p) => p.placement.isPainted).length;
  int get placedCount => _placements.length;

  /// Placements of a step, by swatch number then part.
  List<PlacedSwatch> placementsOf(int stepId) {
    final list = [
      for (final p in _placements)
        if (p.placement.stepId == stepId) p,
    ];
    list.sort((a, b) {
      // A colour with no part comes after the parts.
      final byPart = switch ((a.part, b.part)) {
        (final pa?, final pb?) => comparePartReferences(
          pa.reference,
          pb.reference,
        ),
        (null, null) => 0,
        (null, _) => 1,
        (_, null) => -1,
      };
      if (byPart != 0) return byPart;
      return (_swatches[a.placement.swatchId]?.number ?? 0).compareTo(
        _swatches[b.placement.swatchId]?.number ?? 0,
      );
    });
    return list;
  }

  /// "2e couleur" when the part has several colours at this step and this
  /// is not the first one; null otherwise.
  String? colourRank(PlacedSwatch placed) {
    if (placed.part == null) return null;
    final samePart = [
      for (final p in placementsOf(placed.placement.stepId))
        if (p.part?.id == placed.part!.id) p,
    ];
    final index = samePart.indexWhere(
      (p) => p.placement.id == placed.placement.id,
    );
    return index > 0 ? '${index + 1}e couleur' : null;
  }

  /// Painted and placed colours per swatch, for swatches in use.
  List<SwatchCount> get perSwatch {
    final counts = <int, ({int painted, int total})>{};
    for (final p in _placements) {
      final c = counts[p.placement.swatchId] ?? (painted: 0, total: 0);
      counts[p.placement.swatchId] = (
        painted: c.painted + (p.placement.isPainted ? 1 : 0),
        total: c.total + 1,
      );
    }
    final list = [
      for (final MapEntry(:key, :value) in counts.entries)
        if (_swatches[key] case final swatch?)
          (swatch: swatch, painted: value.painted, total: value.total),
    ];
    return list..sort((a, b) => a.swatch.number.compareTo(b.swatch.number));
  }

  /// Parts already painted for the steps after the current one.
  int get partsPaintedAhead {
    final now = current?.step.number;
    if (now == null) return 0;
    return {
      for (final p in _placements)
        if (p.placement.isPainted && numberOf(p.placement.stepId) > now)
          if (p.part case final part?) part.id,
    }.length;
  }

  /// Unpainted colours of the current step, by colour: blocking.
  List<ColourGroup> get blocking {
    final step = current;
    if (step == null) return const [];
    return _group(
      _placements.where(
        (p) => p.placement.stepId == step.step.id && !p.placement.isPainted,
      ),
    );
  }

  /// For each colour of [blocking], the unpainted parts of later steps:
  /// worth painting while the pot is open.
  List<ColourGroup> get meanwhile {
    final now = current?.step.number;
    if (now == null) return const [];
    final colours = {for (final g in blocking) g.swatch.id};
    return _group(
      _placements.where(
        (p) =>
            colours.contains(p.placement.swatchId) &&
            !p.placement.isPainted &&
            numberOf(p.placement.stepId) > now,
      ),
    );
  }

  /// When nothing blocks: unpainted colours of the next [count] steps
  /// after the current one, to get ahead.
  List<ColourGroup> upcoming({int count = 3}) {
    final now = current?.step.number;
    if (now == null) return const [];
    return _group(
      _placements.where((p) {
        final n = numberOf(p.placement.stepId);
        return !p.placement.isPainted && n > now && n <= now + count;
      }),
    );
  }

  /// Steps covered by a group, as "étape 9" or "étapes 9 à 14".
  String stepsText(ColourGroup group) {
    final numbers = {
      for (final p in group.placements) numberOf(p.placement.stepId),
    }.toList()..sort();
    if (numbers.length == 1) return 'l’étape ${numbers.single}';
    return 'les étapes ${numbers.first} à ${numbers.last}';
  }

  List<ColourGroup> _group(Iterable<PlacedSwatch> placements) {
    final groups = <int, List<PlacedSwatch>>{};
    for (final p in placements) {
      groups.putIfAbsent(p.placement.swatchId, () => []).add(p);
    }
    final list = [
      for (final MapEntry(:key, :value) in groups.entries)
        if (_swatches[key] case final swatch?) ColourGroup(swatch, value),
    ];
    return list..sort((a, b) => a.swatch.number.compareTo(b.swatch.number));
  }
}
