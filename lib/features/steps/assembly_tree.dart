/// Structure of a kit's assembly (ergonomics lot 8), deduced from the step
/// references and the « Sous-ensemble à part » boxes entered at the
/// placement (lot 7). Pure functions, nothing stored here.
///
/// Rule (docs/decisions.md, « Sous-ensembles et planning »):
/// - a step without a reference goes on from the step before;
/// - « Sous-ensemble à part » starts a sub-assembly, which runs up to the
///   step taken up by a reference; it can be built anywhere before the step
///   taking it up;
/// - the step after a sub-assembly taken up goes on from the last step
///   before that sub-assembly;
/// - a sub-assembly never taken up stays the follow-on of the step before.
library;

/// A step as the tree needs it.
typedef TreeStep = ({int id, int number, bool startsSubassembly});

/// A step reference: [stepId] takes up the sub-assembly ending at
/// [fromStepId].
typedef TreeLink = ({int stepId, int fromStepId});

/// A sub-assembly: its own steps, in manual order, and the step taking it
/// up. Sub-assemblies taken up by one of its steps are not in [steps].
class Subassembly {
  Subassembly._(this._resumeAfter);

  final List<int> steps = [];

  /// The step that takes the sub-assembly up.
  late final int takenUpBy;

  /// Last step of the enclosing chain when the sub-assembly started.
  final int? _resumeAfter;

  int get start => steps.first;
  int get end => steps.last;
}

class AssemblyTree {
  AssemblyTree._(this.mainLine, this.subassemblies, this._previous);

  /// Steps of the main line, in manual order.
  final List<int> mainLine;

  /// Sub-assemblies, by first step.
  final List<Subassembly> subassemblies;

  /// The step each step goes on from; absent for the first step of a chain.
  final Map<int, int> _previous;

  late final Map<int, Subassembly> _subOfStep = {
    for (final s in subassemblies)
      for (final id in s.steps) id: s,
  };

  /// The step [stepId] goes on from; null for the first step of a chain.
  int? previousOf(int stepId) => _previous[stepId];

  /// The sub-assembly whose own steps hold [stepId]; null on the main line.
  Subassembly? subassemblyOf(int stepId) => _subOfStep[stepId];

  /// Sub-assemblies taken up by [stepId].
  List<Subassembly> takenUpAt(int stepId) => [
    for (final s in subassemblies)
      if (s.takenUpBy == stepId) s,
  ];

  /// Steps that must be assembled before [stepId]: those it goes on from
  /// and the sub-assemblies it takes up, all the way back.
  Set<int> prerequisitesOf(int stepId) {
    final found = <int>{};
    final todo = [stepId];
    while (todo.isNotEmpty) {
      final id = todo.removeLast();
      final before = [?_previous[id], for (final s in takenUpAt(id)) s.end];
      for (final b in before) {
        if (found.add(b)) todo.add(b);
      }
    }
    return found;
  }

  /// Every step moved with [sub] when it is built elsewhere: its own steps
  /// and those of the sub-assemblies it takes up, all the way down.
  Set<int> blockOf(Subassembly sub) => {
    for (final id in sub.steps) ...[
      id,
      for (final inner in takenUpAt(id)) ...blockOf(inner),
    ],
  };
}

/// Deduces the assembly tree of [steps] (any order) from [links].
/// References that do not take up an earlier step are ignored (shown « à
/// vérifier » at the placement), as are those whose step taken up is not
/// the end of an open sub-assembly: they stay reminders only.
AssemblyTree assemblyTree(Iterable<TreeStep> steps, Iterable<TreeLink> links) {
  final ordered = [...steps]..sort((a, b) => a.number.compareTo(b.number));
  final numberOf = {for (final s in ordered) s.id: s.number};

  // The earliest step taking up each step.
  final takerOf = <int, int>{};
  for (final l in links) {
    final from = numberOf[l.fromStepId];
    final to = numberOf[l.stepId];
    if (from == null || to == null || from >= to) continue;
    final known = takerOf[l.fromStepId];
    if (known == null || to < numberOf[known]!) {
      takerOf[l.fromStepId] = l.stepId;
    }
  }

  final main = <int>[];
  final subs = <Subassembly>[];
  final open = <Subassembly>[];
  final previous = <int, int>{};

  List<int> chain() => open.isEmpty ? main : open.last.steps;

  for (final (index, step) in ordered.indexed) {
    if (step.startsSubassembly && index > 0) {
      final sub = Subassembly._(chain().lastOrNull);
      open.add(sub);
      subs.add(sub);
    } else if (chain().lastOrNull case final last?) {
      previous[step.id] = last;
    }
    chain().add(step.id);
    final taker = takerOf[step.id];
    if (taker != null && open.isNotEmpty) {
      open.removeLast().takenUpBy = taker;
    }
  }

  // Never taken up: back into the enclosing chain, innermost first.
  while (open.isNotEmpty) {
    final sub = open.removeLast();
    subs.remove(sub);
    if (sub._resumeAfter case final last?) previous[sub.start] = last;
    chain().addAll(sub.steps);
  }

  subs.sort((a, b) => numberOf[a.start]!.compareTo(numberOf[b.start]!));
  return AssemblyTree._(main, subs, previous);
}

/// Eric's own assembly order (ergonomics lot 8): the manual's order, with
/// each sub-assembly built elsewhere moved as a block right after the step
/// chosen ([BuildSteps.mountAfterStepId] of its first step).
class AssemblyOrder {
  AssemblyOrder._(this.tree, this.steps, this._moved, this._numberOf);

  /// [mountAfter]: the step each moved sub-assembly is built after, by its
  /// first step. A place no longer possible reads as the manual's order.
  factory AssemblyOrder(
    AssemblyTree tree,
    Iterable<TreeStep> steps,
    Map<int, int> mountAfter,
  ) {
    final ordered = [...steps]..sort((a, b) => a.number.compareTo(b.number));
    final numberOf = {for (final s in ordered) s.id: s.number};
    final order = [for (final s in ordered) s.id];
    final moved = <int, int>{};
    // Outer sub-assemblies first: an inner one then moves inside its block.
    final subs = [...tree.subassemblies]
      ..sort((a, b) => _depth(tree, a).compareTo(_depth(tree, b)));
    for (final sub in subs) {
      final after = mountAfter[sub.start];
      final places = _places(tree, sub, numberOf);
      // A place no longer possible, or the manual's: not moved.
      if (after == null ||
          !places.contains(after) ||
          after == _manualPlace(sub, places, numberOf)) {
        continue;
      }
      final block = tree.blockOf(sub);
      final kept = [
        for (final id in order)
          if (!block.contains(id)) id,
      ];
      final moving = [
        for (final id in order)
          if (block.contains(id)) id,
      ];
      kept.insertAll(kept.indexOf(after) + 1, moving);
      order
        ..clear()
        ..addAll(kept);
      moved[sub.start] = after;
    }
    return AssemblyOrder._(tree, order, moved, numberOf);
  }

  final AssemblyTree tree;

  /// Step ids in Eric's order.
  final List<int> steps;
  final Map<int, int> _moved;
  final Map<int, int> _numberOf;

  late final Map<int, int> _index = {
    for (final (i, id) in steps.indexed) id: i,
  };

  /// Position of [stepId] in Eric's order; -1 for an unknown step.
  int indexOf(int stepId) => _index[stepId] ?? -1;

  /// True when Eric's order is the manual's.
  bool get isManualOrder => _moved.isEmpty;

  /// The step [sub] is built after, when it is moved; null in the manual's
  /// order.
  int? movedAfter(Subassembly sub) => _moved[sub.start];

  /// Steps [sub] can be built right after: those of the chain taking it up,
  /// before the step taking it up, in manual order.
  List<int> placesFor(Subassembly sub) => _places(tree, sub, _numberOf);

  /// The place of [sub] in the manual's order: the step of the chain taking
  /// it up just before its first step; null when none comes before.
  int? manualPlaceOf(Subassembly sub) =>
      _manualPlace(sub, placesFor(sub), _numberOf);

  static int? _manualPlace(
    Subassembly sub,
    List<int> places,
    Map<int, int> numberOf,
  ) {
    final start = numberOf[sub.start]!;
    return places.where((id) => numberOf[id]! < start).lastOrNull;
  }

  static List<int> _places(
    AssemblyTree tree,
    Subassembly sub,
    Map<int, int> numberOf,
  ) {
    final taker = numberOf[sub.takenUpBy]!;
    final chain = tree.subassemblyOf(sub.takenUpBy)?.steps ?? tree.mainLine;
    return [
      for (final id in chain)
        if (numberOf[id]! < taker) id,
    ];
  }

  static int _depth(AssemblyTree tree, Subassembly sub) {
    var depth = 0;
    for (
      var outer = tree.subassemblyOf(sub.takenUpBy);
      outer != null;
      outer = tree.subassemblyOf(outer.takenUpBy)
    ) {
      depth++;
    }
    return depth;
  }
}
