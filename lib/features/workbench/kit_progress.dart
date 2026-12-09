/// Progress of a kit on the workbench, computed from its steps and
/// placements (spec: "Reprise à l'établi"). Nothing here is stored.
library;

import '../../core/database/app_database.dart' show ColourMark, PaletteSwatch;
import '../placements/paint_timing.dart';
import '../placements/placement_repository.dart';
import '../steps/step_repository.dart';

/// Placements of one colour, to paint together.
class ColourGroup {
  const ColourGroup(this.swatch, this.placements);

  final PaletteSwatch swatch;
  final List<PlacedSwatch> placements;

  /// Part references in reading order, once each.
  List<String> get parts =>
      {for (final p in placements) p.partLabel}.toList()
        ..sort(comparePartReferences);
}

/// Painted and placed colours of one swatch.
typedef SwatchCount = ({PaletteSwatch swatch, int painted, int total});

class KitProgress {
  KitProgress({
    required this.steps,
    required this._placements,
    required List<PaletteSwatch> swatches,
    this._marks = const [],
    List<PlacedPart>? parts,
  }) : _swatches = {for (final s in swatches) s.id: s},
       _parts = parts ?? placedPartsOf(_placements);

  final List<StepWithZones> steps;
  final List<PlacedSwatch> _placements;

  /// Placed parts, those fitted without colour too.
  final List<PlacedPart> _parts;

  /// Colour markers boxed on the manual: they count in a step's colours,
  /// with or without a part.
  final List<ColourMark> _marks;
  final Map<int, PaletteSwatch> _swatches;

  late final Map<int, int> _stepNumbers = {
    for (final s in steps) s.step.id: s.step.number,
  };

  int numberOf(int stepId) => _stepNumbers[stepId] ?? 0;

  /// The step after whose assembly a colour is painted; null when it is
  /// painted before assembly, on the sprue (ergonomics lot 6).
  int? paintAfterOf(PlacedSwatch placed) => effectivePaintAfter(
    ownStepId: placed.stepId,
    paintAfterStepId: placed.paintAfterStepId,
    numberOf: (id) => _stepNumbers[id],
  );

  /// As [paintAfterOf], for a colour mark.
  int? markPaintAfterOf(ColourMark mark) => effectivePaintAfter(
    ownStepId: mark.stepId,
    paintAfterStepId: mark.paintAfterStepId,
    numberOf: (id) => _stepNumbers[id],
  );

  bool _before(PlacedSwatch p) => paintAfterOf(p) == null;

  /// Colours of [stepId] painted before its assembly, by part then swatch.
  List<PlacedSwatch> beforeOf(int stepId) =>
      placementsOf(stepId).where(_before).toList();

  /// Colours painted once [stepId] is assembled: its own and those carried
  /// to it from earlier steps, by step placed, then part and swatch.
  List<PlacedSwatch> afterOf(int stepId) {
    final list = [
      for (final p in _placements)
        if (paintAfterOf(p) == stepId) p,
    ];
    list.sort((a, b) {
      final byStep = numberOf(a.stepId).compareTo(numberOf(b.stepId));
      if (byStep != 0) return byStep;
      return _byPartThenSwatch(a, b);
    });
    return list;
  }

  /// Colour marks painted once [stepId] is assembled (nothing to tick).
  List<ColourMark> marksAfterOf(int stepId) => [
    for (final m in _marks)
      if (markPaintAfterOf(m) == stepId) m,
  ];

  /// Parts placed at [stepId], in reading order.
  List<PlacedPart> partsOf(int stepId) => [
    for (final p in _parts)
      if (p.placement.stepId == stepId) p,
  ]..sort((a, b) => comparePartReferences(a.partLabel, b.partLabel));

  /// A part fitted bare at its step: no colour, or all painted after.
  bool fittedBare(PlacedPart placed) =>
      placed.swatches.every((c) => paintAfterOf(c) != null);

  /// What should be painted when arriving on [stepId]: its colours painted
  /// before assembly, and colours to paint after an earlier step, not
  /// ticked yet.
  List<PlacedSwatch> dueOnArrival(int stepId) {
    final now = numberOf(stepId);
    return [
      for (final p in _placements)
        if (!p.isPainted)
          if (paintAfterOf(p) case final after)
            if (after == null ? p.stepId == stepId : numberOf(after) < now) p,
    ]..sort(_byPartThenSwatch);
  }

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

  /// Number of the first step where colour [swatchId] is placed or marked;
  /// null when it is used nowhere yet.
  int? firstStepOf(int swatchId) {
    int? first;
    for (final (stepId, id) in _uses) {
      if (id != swatchId) continue;
      final number = numberOf(stepId);
      if (first == null || number < first) first = number;
    }
    return first;
  }

  /// Steps and swatches of the placed colours and of the colour marks.
  Iterable<(int, int)> get _uses => [
    for (final p in _placements) (p.stepId, p.swatchId),
    for (final m in _marks) (m.stepId, m.swatchId),
  ];

  /// Swatch ids placed or marked on [stepId].
  Set<int> swatchesOn(int stepId) => {
    for (final (step, swatchId) in _uses)
      if (step == stepId) swatchId,
  };

  int get paintedCount => _placements.where((p) => p.isPainted).length;
  int get placedCount => _placements.length;

  /// Placements of a step, by swatch number then part.
  List<PlacedSwatch> placementsOf(int stepId) {
    final list = [
      for (final p in _placements)
        if (p.placement.stepId == stepId) p,
    ];
    list.sort(_byPartThenSwatch);
    return list;
  }

  int _byPartThenSwatch(PlacedSwatch a, PlacedSwatch b) {
    final byPart = comparePartReferences(a.partLabel, b.partLabel);
    if (byPart != 0) return byPart;
    return (_swatches[a.swatchId]?.number ?? 0).compareTo(
      _swatches[b.swatchId]?.number ?? 0,
    );
  }

  /// Number of the step a colour is due for: its own step when painted
  /// before, the step it is painted after otherwise.
  int dueStepOf(PlacedSwatch placed) =>
      numberOf(paintAfterOf(placed) ?? placed.stepId);

  /// "2e couleur" when the part has several colours at this step and this
  /// is not the first one; null otherwise.
  String? colourRank(PlacedSwatch placed) {
    final samePart = [
      for (final p in placementsOf(placed.stepId))
        if (p.part.id == placed.part.id) p,
    ];
    final index = samePart.indexWhere((p) => p.id == placed.id);
    return index > 0 ? '${index + 1}e couleur' : null;
  }

  /// Painted and placed colours per swatch, for swatches in use.
  List<SwatchCount> get perSwatch {
    final counts = <int, ({int painted, int total})>{};
    for (final p in _placements) {
      final c = counts[p.swatchId] ?? (painted: 0, total: 0);
      counts[p.swatchId] = (
        painted: c.painted + (p.isPainted ? 1 : 0),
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
        if (p.isPainted && dueStepOf(p) > now) p.part.id,
    }.length;
  }

  /// What must be painted before assembling the current step, by colour:
  /// its colours painted before, and those to paint after an earlier step.
  List<ColourGroup> get blocking {
    final step = current;
    if (step == null) return const [];
    return _group(dueOnArrival(step.step.id));
  }

  /// For each colour of [blocking], the unpainted parts of later steps
  /// painted on the sprue: worth painting while the pot is open. Colours
  /// painted after assembly wait for their step.
  List<ColourGroup> get meanwhile {
    final now = current?.step.number;
    if (now == null) return const [];
    final colours = {for (final g in blocking) g.swatch.id};
    return _group(
      _placements.where(
        (p) =>
            colours.contains(p.swatchId) &&
            !p.isPainted &&
            _before(p) &&
            numberOf(p.stepId) > now,
      ),
    );
  }

  /// When nothing blocks: unpainted colours painted on the sprue for the
  /// next [count] steps after the current one, to get ahead.
  List<ColourGroup> upcoming({int count = 3}) {
    final now = current?.step.number;
    if (now == null) return const [];
    return _group(
      _placements.where((p) {
        final n = numberOf(p.stepId);
        return !p.isPainted && _before(p) && n > now && n <= now + count;
      }),
    );
  }

  /// Steps covered by a group, as "l'étape 9" or "les étapes 9 à 14";
  /// « après l'étape 9 » when all its colours are painted after assembly.
  String stepsText(ColourGroup group) {
    final numbers = {for (final p in group.placements) dueStepOf(p)}.toList()
      ..sort();
    final after = group.placements.every((p) => !_before(p));
    final text = numbers.length == 1
        ? 'l’étape ${numbers.single}'
        : 'les étapes ${numbers.first} à ${numbers.last}';
    return after ? 'après $text' : text;
  }

  List<ColourGroup> _group(Iterable<PlacedSwatch> placements) {
    final groups = <int, List<PlacedSwatch>>{};
    for (final p in placements) {
      groups.putIfAbsent(p.swatchId, () => []).add(p);
    }
    final list = [
      for (final MapEntry(:key, :value) in groups.entries)
        if (_swatches[key] case final swatch?) ColourGroup(swatch, value),
    ];
    return list..sort((a, b) => a.swatch.number.compareTo(b.swatch.number));
  }
}
