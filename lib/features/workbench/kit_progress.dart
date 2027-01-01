/// Progress of a kit on the workbench, computed from its steps and
/// placements (spec: "Reprise à l'établi"). Nothing here is stored.
library;

import '../../core/database/app_database.dart'
    show ColourMark, PaletteSwatch, StepLink;
import '../placements/paint_timing.dart';
import '../placements/placement_repository.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/assembly_tree.dart';
import '../steps/step_repository.dart';
import '../variants/variant_data.dart' show compareSwatches;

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
    this._links = const [],
    bool Function(int swatchId)? toBuy,
  }) : _toBuy = toBuy ?? _nothingToBuy,
       _swatches = {for (final s in swatches) s.id: s},
       _parts = parts ?? placedPartsOf(_placements);

  /// Steps in the manual's order.
  final List<StepWithZones> steps;

  /// Step references, from which the assembly tree is deduced (lot 8).
  final List<StepLink> _links;
  final List<PlacedSwatch> _placements;

  /// Placed parts, those fitted without colour too.
  final List<PlacedPart> _parts;

  /// Colour markers boxed on the manual: they count in a step's colours,
  /// with or without a part.
  final List<ColourMark> _marks;
  final Map<int, PaletteSwatch> _swatches;

  /// A colour of the active scheme with nothing in stock and a catalogue
  /// paint to buy ([SwatchReview.toBuy], from `resolveScheme`; lot 12).
  final bool Function(int swatchId) _toBuy;
  static bool _nothingToBuy(int swatchId) => false;

  late final Map<int, int> _stepNumbers = {
    for (final s in steps) s.step.id: s.step.number,
  };

  int numberOf(int stepId) => _stepNumbers[stepId] ?? 0;

  late final List<TreeStep> _treeSteps = [
    for (final s in steps)
      (
        id: s.step.id,
        number: s.step.number,
        startsSubassembly: s.step.startsSubassembly,
      ),
  ];

  /// Main line and sub-assemblies (ergonomics lot 8).
  late final AssemblyTree tree = assemblyTree(_treeSteps, [
    for (final l in _links) (stepId: l.stepId, fromStepId: l.fromStepId),
  ]);

  /// Eric's own assembly order (ergonomics lot 8).
  late final AssemblyOrder order = AssemblyOrder(tree, _treeSteps, {
    for (final s in steps) s.step.id: ?s.step.mountAfterStepId,
  });

  late final Map<int, StepWithZones> _stepById = {
    for (final s in steps) s.step.id: s,
  };

  /// Steps in Eric's order.
  late final List<StepWithZones> ordered = [
    for (final id in order.steps) _stepById[id]!,
  ];

  StepWithZones? stepOf(int stepId) => _stepById[stepId];

  /// True when [stepId] is finished, or counted as such in [alsoDone].
  bool isDone(int stepId, [Set<int> alsoDone = const {}]) =>
      alsoDone.contains(stepId) || (_stepById[stepId]?.step.isDone ?? false);

  /// Steps to assemble before [stepId] (what it goes on from and the
  /// sub-assemblies it takes up) not finished yet, in Eric's order.
  List<StepWithZones> unfinishedBefore(int stepId) {
    final before = tree.prerequisitesOf(stepId);
    return [
      for (final s in ordered)
        if (before.contains(s.step.id) && !s.step.isDone) s,
    ];
  }

  /// A colour painted after assembly can be painted once its step is
  /// finished, whatever the order (ergonomics lot 8).
  bool isAvailable(PlacedSwatch placed, [Set<int> alsoDone = const {}]) =>
      switch (paintAfterOf(placed)) {
        null => true,
        final after => isDone(after, alsoDone),
      };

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

  /// Placed colours of swatch [swatchId], all steps.
  List<PlacedSwatch> coloursOf(int swatchId) => [
    for (final p in _placements)
      if (p.swatchId == swatchId) p,
  ];

  /// Colour marks of swatch [swatchId], all steps.
  List<ColourMark> marksOfSwatch(int swatchId) => [
    for (final m in _marks)
      if (m.swatchId == swatchId) m,
  ];

  /// Steps using swatch [swatchId] (placed or marked), in Eric's order.
  List<StepWithZones> stepsUsing(int swatchId) => [
    for (final s in ordered)
      if (swatchesOn(s.step.id).contains(swatchId)) s,
  ];

  /// Colour marks boxed on [stepId].
  List<ColourMark> marksOf(int stepId) => [
    for (final m in _marks)
      if (m.stepId == stepId) m,
  ];

  /// A mark no part of its step explains: it is ticked by itself (lot
  /// 17b). Next to a part of its colour, a mark is the printed reminder of
  /// that part.
  bool isLooseMark(ColourMark mark) => !_placements.any(
    (p) => p.stepId == mark.stepId && p.swatchId == mark.swatchId,
  );

  /// A mark ticked painted or, never ticked, one that must have been: a
  /// step that waited for it is assembled (lot 17).
  bool isMarkDone(ColourMark mark) {
    if (mark.isPainted) return true;
    final after = markPaintAfterOf(mark);
    if (after == null) return isDone(mark.stepId);
    return isDone(after) && fittedOn(after).any(isDone);
  }

  /// The steps right before [stepId]: the one it goes on from and the end
  /// of each sub-assembly it takes up.
  Set<int> rightBefore(int stepId) => {
    ?tree.previousOf(stepId),
    for (final s in tree.takenUpAt(stepId)) s.end,
  };

  /// The steps fitted right on [stepId], in Eric's order.
  List<int> fittedOn(int stepId) => [
    for (final s in ordered)
      if (rightBefore(s.step.id).contains(stepId)) s.step.id,
  ];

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

  /// What should be painted when arriving on [stepId], not ticked yet: its
  /// colours painted before assembly, and those to paint after a step
  /// assembled into it and finished (ergonomics lot 8: whatever the order).
  /// [alsoDone]: steps just finished, counted as such.
  List<PlacedSwatch> dueOnArrival(int stepId, {Set<int> alsoDone = const {}}) {
    final before = tree.prerequisitesOf(stepId);
    return [
      for (final p in _placements)
        if (!p.isPainted)
          if (paintAfterOf(p) case final after)
            if (after == null
                ? p.stepId == stepId
                : before.contains(after) && isDone(after, alsoDone))
              p,
    ]..sort(_byPartThenSwatch);
  }

  /// « Assemblage sans peinture » (ergonomics lot 11): a step not finished
  /// with nothing left to paint before its assembly. Its own colours
  /// painted before are all ticked (or it has none), and it has no colour
  /// mark painted before without a part: such a mark counts as to paint until
  /// it is ticked (lot 17b), unless a part of the step has that
  /// colour (the mark is then the printed reminder of that part, whose
  /// timing decides; revised with Eric on 10/12/2026 on the Shelby).
  /// Lot 12: a step [blockedBy] a paint to buy is not paint-free either.
  bool paintFree(int stepId) {
    if (isDone(stepId)) return false;
    if (blockedBy(stepId).isNotEmpty) return false;
    if (marksOf(stepId).any(
      (m) => !m.isPainted && markPaintAfterOf(m) == null && isLooseMark(m),
    )) {
      return false;
    }
    return beforeOf(stepId).every((p) => p.isPainted);
  }

  /// « Prêt à monter » (lot 11): [paintFree], the steps right before it
  /// finished (the one it goes on from in its chain, the end of each
  /// sub-assembly it takes up; none for the start of a sub-assembly), and
  /// nothing painted after a finished step left to paint before fitting it
  /// ([dueOnArrival]). Only the steps right before: one finished out of
  /// order (« seulement celle-ci ») counts.
  bool readyToMount(int stepId) =>
      paintFree(stepId) && reachable(stepId) && dueOnArrival(stepId).isEmpty;

  /// Not finished, and the steps right before it finished: the one it goes
  /// on from in its chain, the end of each sub-assembly it takes up (none
  /// for the start of a sub-assembly). Lot 12, out of [readyToMount].
  bool reachable(int stepId) {
    if (isDone(stepId)) return false;
    return rightBefore(stepId).every(isDone);
  }

  /// « Bloquée par une peinture manquante » (lot 12): for a [reachable]
  /// step, the colours due before assembling it ([dueOnArrival]) with a
  /// paint to buy, by part then swatch; empty when it is not blocked.
  List<PlacedSwatch> blockedBy(int stepId) => _blocked.putIfAbsent(
    stepId,
    () => reachable(stepId)
        ? [
            for (final p in dueOnArrival(stepId))
              if (_toBuy(p.swatchId)) p,
          ]
        : const [],
  );
  late final Map<int, List<PlacedSwatch>> _blocked = {};

  /// Swatches [stepId] is [blockedBy], once each, by swatch number.
  List<PaletteSwatch> blockingSwatchesOf(int stepId) {
    final ids = {for (final p in blockedBy(stepId)) p.swatchId};
    return [for (final id in ids) ?_swatches[id]]
      ..sort((a, b) => a.number.compareTo(b.number));
  }

  /// [reachable] steps, in Eric's order.
  late final List<StepWithZones> reachableSteps = [
    for (final s in ordered)
      if (reachable(s.step.id)) s,
  ];

  /// Steps [blockedBy] a paint to buy, in Eric's order.
  late final List<StepWithZones> blockedSteps = [
    for (final s in ordered)
      if (blockedBy(s.step.id).isNotEmpty) s,
  ];

  /// What each paint to buy unblocks: its swatch and the steps (numbers,
  /// sorted) it blocks; most steps first, then by swatch number.
  late final List<({PaletteSwatch swatch, List<int> steps})> unblocks = () {
    final steps = <int, Set<int>>{};
    for (final s in blockedSteps) {
      for (final p in blockedBy(s.step.id)) {
        steps.putIfAbsent(p.swatchId, () => {}).add(s.step.number);
      }
    }
    final list = [
      for (final MapEntry(:key, :value) in steps.entries)
        if (_swatches[key] case final swatch?)
          (swatch: swatch, steps: value.toList()..sort()),
    ];
    return list..sort((a, b) {
      final byCount = b.steps.length.compareTo(a.steps.length);
      if (byCount != 0) return byCount;
      return compareSwatches(a.swatch, b.swatch);
    });
  }();

  /// [paintFree] steps, in Eric's order.
  late final List<StepWithZones> paintFreeSteps = [
    for (final s in ordered)
      if (paintFree(s.step.id)) s,
  ];

  /// [readyToMount] steps, in Eric's order.
  late final List<StepWithZones> readyToMountSteps = [
    for (final s in paintFreeSteps)
      if (readyToMount(s.step.id)) s,
  ];

  /// Swatch ids of [stepId] painted after assembly (its own colours and
  /// marks, and those carried to it), by swatch number.
  List<PaletteSwatch> afterSwatchesOf(int stepId) {
    final ids = {
      for (final p in placementsOf(stepId))
        if (!_before(p)) p.swatchId,
      for (final p in afterOf(stepId)) p.swatchId,
      for (final m in marksOf(stepId))
        if (markPaintAfterOf(m) != null) m.swatchId,
      for (final m in marksAfterOf(stepId)) m.swatchId,
    };
    return [for (final id in ids) ?_swatches[id]]
      ..sort((a, b) => a.number.compareTo(b.number));
  }

  int get doneCount => steps.where((s) => s.step.isDone).length;

  /// The step to work on: the first one not finished in Eric's order; null
  /// when all are.
  StepWithZones? get current =>
      ordered.where((s) => !s.step.isDone).firstOrNull;

  /// The step to go to once [stepId] is finished: the next one not finished
  /// in Eric's order, else the first one not finished; null when none is
  /// left. [alsoDone]: steps just finished, counted as such.
  StepWithZones? nextAfter(int stepId, {Set<int> alsoDone = const {}}) {
    bool open(StepWithZones s) =>
        s.step.id != stepId && !isDone(s.step.id, alsoDone);
    final index = order.indexOf(stepId);
    return ordered.skip(index + 1).where(open).firstOrNull ??
        ordered.where(open).firstOrNull;
  }

  /// Steps not finished after the current one, in Eric's order.
  Iterable<StepWithZones> get _ahead {
    final current = this.current;
    if (current == null) return const [];
    return ordered
        .skip(order.indexOf(current.step.id) + 1)
        .where((s) => !s.step.isDone);
  }

  /// The step to work on and the next one not finished (the colours to
  /// have now).
  List<StepWithZones> get currentAndNext {
    final current = this.current;
    if (current == null) return const [];
    return [current, ..._ahead.take(1)];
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
    return list..sort((a, b) => compareSwatches(a.swatch, b.swatch));
  }

  /// Parts already painted for steps not finished, other than the current
  /// one.
  int get partsPaintedAhead {
    final now = current?.step.id;
    if (now == null) return 0;
    return {
      for (final p in _placements)
        if (p.isPainted)
          if (paintAfterOf(p) ?? p.stepId case final due)
            if (due != now && !isDone(due)) p.part.id,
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
  ///
  /// Lot 8: parts of any step not finished, in any order, and colours
  /// painted after a step already finished.
  List<ColourGroup> get meanwhile {
    final now = current?.step.id;
    if (now == null) return const [];
    final colours = {for (final g in blocking) g.swatch.id};
    final due = {
      for (final g in blocking)
        for (final p in g.placements) p.id,
    };
    return _group(
      _placements.where(
        (p) =>
            colours.contains(p.swatchId) &&
            !p.isPainted &&
            !due.contains(p.id) &&
            (_before(p)
                ? p.stepId != now && !isDone(p.stepId)
                : isAvailable(p)),
      ),
    );
  }

  /// When nothing blocks: unpainted colours painted on the sprue for the
  /// next [count] steps not finished after the current one, in Eric's
  /// order, to get ahead.
  List<ColourGroup> upcoming({int count = 3}) {
    final next = {for (final s in _ahead.take(count)) s.step.id};
    return _group(
      _placements.where(
        (p) => !p.isPainted && _before(p) && next.contains(p.stepId),
      ),
    );
  }

  /// Steps covered by a group, as "l'étape 9", "les étapes 9 à 14" or « les
  /// étapes 4, 7 et 8 » when they do not follow; « après l'étape 9 » when
  /// all its colours are painted after assembly.
  String stepsText(ColourGroup group) {
    final numbers = {for (final p in group.placements) dueStepOf(p)}.toList()
      ..sort();
    final after = group.placements.every((p) => !_before(p));
    final following = numbers.last - numbers.first == numbers.length - 1;
    final text = numbers.length == 1
        ? 'l’étape ${numbers.single}'
        : following
        ? 'les étapes ${numbers.first} à ${numbers.last}'
        : 'les étapes ${frenchList([for (final n in numbers) '$n'])}';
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
    return list..sort((a, b) => compareSwatches(a.swatch, b.swatch));
  }
}
