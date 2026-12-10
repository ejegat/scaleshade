/// Structure of a kit's assembly (ergonomics lot 8), deduced from the step
/// references and the « Sous-ensemble à part » boxes entered at the
/// placement (lot 7). Pure functions, nothing stored here.
///
/// Rule (docs/decisions.md, « Sous-ensembles et planning », revised with
/// Eric on 10/12/2026 on the Shelby, where Revell prints a reference on
/// every step that assembles):
/// - a reference says the step takes up the step referred to; a reference
///   to the step just before goes on from it;
/// - a step goes on from the last assembly left open (not taken up yet),
///   unless that one is taken up by a reference further on: then it starts
///   from loose parts (Revell: 4 taken up at 6, so 5 starts apart);
/// - « Sous-ensemble à part » starts from loose parts in any case (Platz,
///   where the step before is taken up nowhere); a sub-assembly so started
///   and never taken up stays the follow-on of the step before;
/// - a step that only takes up references goes on from the one started
///   first, the others are sub-assemblies it takes up;
/// - a sub-assembly can be taken up by several steps (four wheels built at
///   one step, fitted front and rear at two others); it is built before the
///   first of them.
library;

/// A step as the tree needs it.
typedef TreeStep = ({int id, int number, bool startsSubassembly});

/// A step reference: [stepId] takes up the sub-assembly ending at
/// [fromStepId].
typedef TreeLink = ({int stepId, int fromStepId});

/// A sub-assembly: its own steps, in manual order, and the steps taking it
/// up. Sub-assemblies taken up by one of its steps are not in [steps].
class Subassembly {
  Subassembly._(this.steps, this.takers);

  final List<int> steps;

  /// The steps that take the sub-assembly up, in manual order.
  final List<int> takers;

  /// The first step taking it up: it is built before this one.
  int get takenUpBy => takers.first;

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
      if (s.takers.contains(stepId)) s,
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
  /// and those of the sub-assemblies it takes up first, all the way down.
  Set<int> blockOf(Subassembly sub) => {
    for (final id in sub.steps) ...[
      id,
      for (final inner in takenUpAt(id))
        if (inner.takenUpBy == id) ...blockOf(inner),
    ],
  };
}

/// Deduces the assembly tree of [steps] (any order) from [links]; see the
/// rule above. References that do not take up an earlier step are ignored
/// (shown « à vérifier » at the placement); a reference to a step inside
/// another chain, not its end, is a reminder only.
AssemblyTree assemblyTree(Iterable<TreeStep> steps, Iterable<TreeLink> links) {
  final ordered = [...steps]..sort((a, b) => a.number.compareTo(b.number));
  final numberOf = {for (final s in ordered) s.id: s.number};

  // Valid references: the steps each step takes up, and who takes each up.
  final takes = <int, Set<int>>{};
  final takersOf = <int, Set<int>>{};
  for (final l in links) {
    final from = numberOf[l.fromStepId];
    final to = numberOf[l.stepId];
    if (from == null || to == null || from >= to) continue;
    takes.putIfAbsent(l.stepId, () => {}).add(l.fromStepId);
    takersOf.putIfAbsent(l.fromStepId, () => {}).add(l.stepId);
  }
  bool takenUpAfter(int stepId, int number) =>
      (takersOf[stepId] ?? const {}).any((t) => numberOf[t]! > number);

  final previous = <int, int>{};
  final startOf = <int, int>{};

  /// For a step starting a chain: the last assembly left open before it.
  final resumeAfter = <int, int>{};
  final caseStarts = <int>{};

  /// Assemblies not taken up yet, most recent last.
  final open = <int>[];

  for (final (index, step) in ordered.indexed) {
    final id = step.id;
    final number = step.number;
    final explicit = takes[id] ?? const <int>{};
    final apart = step.startsSubassembly && index > 0;
    int? before;
    if (!apart) {
      // The last assembly left open that no later step takes up.
      before = open.reversed
          .where((o) => !explicit.contains(o) && !takenUpAfter(o, number))
          .firstOrNull;
      // Only references: go on from the one started first.
      if (before == null && explicit.isNotEmpty) {
        final candidates =
            [
              for (final e in explicit)
                if (open.contains(e)) e,
            ]..sort(
              (a, b) => numberOf[startOf[a]]!.compareTo(numberOf[startOf[b]]!),
            );
        before = candidates.firstOrNull;
      }
    }
    if (before != null) {
      previous[id] = before;
      startOf[id] = startOf[before]!;
    } else {
      startOf[id] = id;
      if (open.lastOrNull case final last?) resumeAfter[id] = last;
      if (apart) caseStarts.add(id);
    }
    open
      ..remove(before)
      ..removeWhere(explicit.contains)
      ..add(id);
  }

  // Chains and the steps taking up their end, until stable: a chain never
  // taken up goes back after the step before it.
  final last = ordered.lastOrNull?.id;
  while (true) {
    final chains = _chains(ordered, previous);
    List<int> takersOfChain(List<int> chain) => [
      for (final t in takersOf[chain.last] ?? const <int>{})
        if (!chain.contains(t)) t,
    ]..sort((a, b) => numberOf[a]!.compareTo(numberOf[b]!));
    final untaken = [
      for (final c in chains)
        if (takersOfChain(c).isEmpty &&
            resumeAfter.containsKey(c.first) &&
            (caseStarts.contains(c.first) || !c.contains(last)))
          c,
    ];
    if (untaken.isEmpty) {
      final mainChain = chains.firstWhere(
        (c) => c.contains(last),
        orElse: () => const [],
      );
      final main = <int>[...mainChain];
      final subs = <Subassembly>[];
      for (final c in chains) {
        if (identical(c, mainChain)) continue;
        final takers = takersOfChain(c);
        if (takers.isEmpty) {
          main.addAll(c); // A first chain never taken up: drawn on the line.
        } else {
          subs.add(Subassembly._(c, takers));
        }
      }
      main.sort((a, b) => numberOf[a]!.compareTo(numberOf[b]!));
      subs.sort((a, b) => numberOf[a.start]!.compareTo(numberOf[b.start]!));
      return AssemblyTree._(main, subs, previous);
    }
    // Case-started first: « Sous-ensemble à part » never taken up.
    untaken.sort(
      (a, b) => (caseStarts.contains(a.first) ? 0 : 1).compareTo(
        caseStarts.contains(b.first) ? 0 : 1,
      ),
    );
    final chain = untaken.first;
    previous[chain.first] = resumeAfter.remove(chain.first)!;
  }
}

/// The chains of [ordered] steps through [previous], each in manual order.
List<List<int>> _chains(List<TreeStep> ordered, Map<int, int> previous) {
  final next = <int, List<int>>{};
  for (final MapEntry(:key, :value) in previous.entries) {
    next.putIfAbsent(value, () => []).add(key);
  }
  final chains = <List<int>>[];
  for (final step in ordered) {
    if (previous.containsKey(step.id)) continue;
    final chain = <int>[];
    final todo = [step.id];
    while (todo.isNotEmpty) {
      final id = todo.removeAt(0);
      chain.add(id);
      todo.addAll(next[id] ?? const []);
    }
    final index = {for (final (i, s) in ordered.indexed) s.id: i};
    chain.sort((a, b) => index[a]!.compareTo(index[b]!));
    chains.add(chain);
  }
  return chains;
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
