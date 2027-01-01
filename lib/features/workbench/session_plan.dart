/// The assembly and painting sessions of a kit (ergonomics lot 17a,
/// docs/specs_seances.md §4): everything that can be assembled, then
/// everything that can be painted, again until the end. Pure functions on
/// the tasks left; `session_tasks.dart` makes them from a [KitProgress].
/// Nothing here is stored.
library;

/// A step left to assemble. [waitsFor]: the steps to assemble before it. A
/// step not in the plan (finished) is not waited for.
class PlanStep {
  const PlanStep(this.id, {this.waitsFor = const {}});

  final int id;
  final Set<int> waitsFor;
}

/// A colour left to paint, on a part or on a colour mark without a part.
class PlanPaint {
  const PlanPaint({
    required this.swatchId,
    required this.stepId,
    this.afterStepId,
    this.placementId,
    this.colourId,
    this.markId,
    this.waitsFor = const {},
    this.blocks = const {},
  });

  final int swatchId;

  /// The step where the part is placed or the mark boxed.
  final int stepId;

  /// The step it is painted after; null when painted before assembly.
  final int? afterStepId;

  /// The placed part painted; null for a mark. A part fitted at two steps
  /// (two copies of a wheel) is placed, and painted, twice.
  final int? placementId;

  /// The row of the placed colour (`PlacedSwatch.id`) or of the mark.
  final int? colourId;
  final int? markId;

  /// Steps to assemble before painting, and steps that wait for the paint.
  final Set<int> waitsFor;
  final Set<int> blocks;
}

/// Placed parts painted by [paints], once each; a mark is not a part.
int _partCount(Iterable<PlanPaint> paints) =>
    {for (final p in paints) ?p.placementId}.length;

/// « Montage 2 » or « Peinture 1 ».
sealed class PlanSession {
  const PlanSession(this.number);

  /// Painting n comes after assembly n. There is no assembly 1 when
  /// nothing can be assembled before the first paint.
  final int number;
}

class AssemblySession extends PlanSession {
  const AssemblySession(super.number, this.groups);

  /// By the colour they let paint, the biggest first; « Autres montages »
  /// (no colour) last. A step always comes after those it waits for.
  final List<AssemblyGroup> groups;

  List<int> get steps => [for (final g in groups) ...g.steps];
}

/// Steps assembled for the same colour.
class AssemblyGroup {
  const AssemblyGroup(
    this.steps, {
    this.swatchId,
    this.paintingNumber,
    this.partCount = 0,
  });

  final List<int> steps;

  /// The colour painted thanks to them, the number of its painting session
  /// and the parts it then paints; null for « Autres montages ».
  final int? swatchId;
  final int? paintingNumber;
  final int partCount;
}

class PaintingSession extends PlanSession {
  const PaintingSession(super.number, {required this.due, required this.ahead});

  /// « Pour débloquer la suite »: cannot wait for a later session.
  final List<PaintingColour> due;

  /// « À prendre en avance »: could wait for a later session.
  final List<PaintingColour> ahead;
}

/// What is painted with one colour; a colour can be both due and ahead.
class PaintingColour {
  const PaintingColour(this.swatchId, this.paints);

  final int swatchId;
  final List<PlanPaint> paints;

  int get partCount => _partCount(paints);
}

class SessionPlan {
  const SessionPlan(this.sessions, {this.loop = const []});

  final List<PlanSession> sessions;

  /// Steps waiting for one another; empty when everything can be done.
  /// What they hold back is not in [sessions] either.
  final List<int> loop;
}

/// Plans what is left. [steps] are in Eric's order; [compareColours] sorts
/// swatch ids from light to dark.
SessionPlan planSessions({
  required List<PlanStep> steps,
  required List<PlanPaint> paints,
  required Comparator<int> compareColours,
}) {
  final planned = {for (final s in steps) s.id};
  final paintsBefore = <int, List<PlanPaint>>{};
  for (final p in paints) {
    for (final id in p.blocks) {
      paintsBefore.putIfAbsent(id, () => []).add(p);
    }
  }

  // As soon as possible: round r is assembly r then painting r.
  final assembledAt = <int, int>{};
  final earliest = <PlanPaint, int>{};
  final rounds = <List<PlanStep>>[];
  bool assembled(Set<int> ids) =>
      ids.every((id) => !planned.contains(id) || assembledAt.containsKey(id));
  while (true) {
    final round = rounds.length;
    final now = <int>{};
    var progress = true;
    while (progress) {
      progress = false;
      for (final s in steps) {
        if (assembledAt.containsKey(s.id) ||
            !assembled(s.waitsFor) ||
            !(paintsBefore[s.id] ?? const []).every(earliest.containsKey)) {
          continue;
        }
        assembledAt[s.id] = round;
        now.add(s.id);
        progress = true;
      }
    }
    final painted = [
      for (final p in paints)
        if (!earliest.containsKey(p) && assembled(p.waitsFor)) p,
    ];
    if (now.isEmpty && painted.isEmpty) break;
    for (final p in painted) {
      earliest[p] = round;
    }
    rounds.add([
      for (final s in steps)
        if (now.contains(s.id)) s,
    ]);
  }

  // Each paint can slide until the session before the assembly waiting for
  // it: no session more, no assembly later.
  final lastPainting = earliest.values.fold(0, (a, b) => a > b ? a : b);
  final latest = {
    for (final p in earliest.keys)
      p: p.blocks
          .map((id) => assembledAt[id])
          .nonNulls
          .fold(lastPainting, (late, at) => at - 1 < late ? at - 1 : late),
  };

  final bySwatch = <int, List<PlanPaint>>{};
  for (final p in earliest.keys) {
    bySwatch.putIfAbsent(p.swatchId, () => []).add(p);
  }
  final swatchIds = bySwatch.keys.toList()..sort(compareColours);
  final paintedAt = <PlanPaint, int>{};
  for (final colour in bySwatch.values) {
    final sessions = _fewestSessions([
      for (final p in colour) (earliest[p]!, latest[p]!),
    ]);
    for (final p in colour) {
      paintedAt[p] = sessions.firstWhere((s) => s >= earliest[p]!);
    }
  }

  List<PaintingColour> coloursAt(int round, {required bool due}) => [
    for (final id in swatchIds)
      if ([
            for (final p in bySwatch[id]!)
              if (paintedAt[p] == round && (latest[p] == round) == due) p,
          ]
          case final list when list.isNotEmpty)
        PaintingColour(id, list),
  ];

  // The colours a step lets paint, biggest first.
  final targets = <(int, int), List<PlanPaint>>{};
  for (final p in earliest.keys) {
    targets.putIfAbsent((p.swatchId, paintedAt[p]!), () => []).add(p);
  }
  final ranked = targets.keys.toList()
    ..sort((a, b) {
      final (pa, pb) = (targets[a]!, targets[b]!);
      final byParts = _partCount(pb).compareTo(_partCount(pa));
      if (byParts != 0) return byParts;
      final byCount = pb.length.compareTo(pa.length);
      if (byCount != 0) return byCount;
      final bySession = a.$2.compareTo(b.$2);
      return bySession != 0 ? bySession : compareColours(a.$1, b.$1);
    });

  List<AssemblyGroup> groupsOf(List<PlanStep> round) {
    final left = {for (final s in round) s.id: s};
    final groups = <AssemblyGroup>[];
    for (final key in ranked) {
      // The steps the colour waits for, and those they wait for in the
      // same session: these then never come in a later group.
      final needed = <int>{};
      final todo = [for (final p in targets[key]!) ...p.waitsFor];
      while (todo.isNotEmpty) {
        final id = todo.removeLast();
        if (left[id] case final step? when needed.add(id)) {
          todo.addAll(step.waitsFor);
        }
      }
      if (needed.isEmpty) continue;
      groups.add(
        AssemblyGroup(
          [
            for (final s in round)
              if (needed.contains(s.id)) s.id,
          ],
          swatchId: key.$1,
          paintingNumber: key.$2 + 1,
          partCount: _partCount(targets[key]!),
        ),
      );
      needed.forEach(left.remove);
    }
    if (left.isNotEmpty) {
      groups.add(
        AssemblyGroup([
          for (final s in round)
            if (left.containsKey(s.id)) s.id,
        ]),
      );
    }
    return groups;
  }

  return SessionPlan([
    for (final (round, assembly) in rounds.indexed) ...[
      if (assembly.isNotEmpty) AssemblySession(round + 1, groupsOf(assembly)),
      if (paintedAt.containsValue(round))
        PaintingSession(
          round + 1,
          due: coloursAt(round, due: true),
          ahead: coloursAt(round, due: false),
        ),
    ],
  ], loop: _loop(steps, paintsBefore, assembledAt.keys.toSet()));
}

/// The fewest sessions with one inside each (earliest, latest) range, each
/// as early as possible; in order.
List<int> _fewestSessions(List<(int, int)> ranges) {
  final sessions = <int>[];
  // The range starting last needs a session no earlier than its start: take
  // it there, where it serves the most ranges starting before.
  for (final (early, late) in [
    ...ranges,
  ]..sort((a, b) => b.$1.compareTo(a.$1))) {
    if (!sessions.any((s) => early <= s && s <= late)) sessions.add(early);
  }
  return sessions.reversed.toList();
}

/// The steps not [assembled] that wait for themselves, directly or through
/// others and their paints; those only held back by them are left out.
List<int> _loop(
  List<PlanStep> steps,
  Map<int, List<PlanPaint>> paintsBefore,
  Set<int> assembled,
) {
  final waits = {
    for (final s in steps)
      if (!assembled.contains(s.id))
        s.id: {
          ...s.waitsFor,
          for (final p in paintsBefore[s.id] ?? const <PlanPaint>[])
            ...p.waitsFor,
        },
  };
  bool waitsForItself(int id) {
    final seen = <int>{};
    final todo = [...waits[id]!];
    while (todo.isNotEmpty) {
      final next = todo.removeLast();
      if (next == id) return true;
      if (seen.add(next)) todo.addAll(waits[next] ?? const {});
    }
    return false;
  }

  return [
    for (final id in waits.keys)
      if (waitsForItself(id)) id,
  ];
}
