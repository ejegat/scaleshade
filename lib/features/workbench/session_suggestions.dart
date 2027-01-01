/// « Monter d'abord, peindre ensuite » (ergonomics lot 17c,
/// docs/specs_seances.md §7): steps and sub-assemblies of a single colour
/// worth assembling before they are painted. Pure, nothing stored here; a
/// refusal is kept by `kept_before.dart`.
library;

import 'session_plan.dart';
import 'session_progress.dart';
import 'session_tasks.dart';

/// A step, or a whole sub-assembly, to assemble first.
class MountFirst {
  const MountFirst({
    required this.steps,
    required this.end,
    required this.swatchId,
    required this.placements,
    required this.colours,
    required this.partCount,
    required this.sessionNumber,
    required this.sessionsBefore,
    required this.sessionsAfter,
    required this.advanced,
  });

  /// In Eric's order; several for a sub-assembly.
  final List<int> steps;

  /// The step it is painted after: the last one.
  final int end;
  final int swatchId;

  /// Placed parts and their colours (`PlacedSwatch.id`) now painted before
  /// assembly: what accepting changes.
  final Set<int> placements;
  final Set<int> colours;

  /// All its placed parts, those already painted after assembly too.
  final int partCount;

  /// The assembly session it is offered in.
  final int sessionNumber;
  final int sessionsBefore;
  final int sessionsAfter;

  /// Steps assembled in an earlier session, its own included.
  final Set<int> advanced;

  bool get isSubassembly => steps.length > 1;
  int get sessionsSaved => sessionsBefore - sessionsAfter;
}

/// What is worth assembling first, the best first. Only when it saves a
/// session or brings assembly forward, with no session more and no step
/// later.
List<MountFirst> mountFirst(SessionProgress sessions) {
  final plan = sessions.plan;
  if (plan.loop.isNotEmpty) return const [];
  final progress = sessions.progress;
  final found = [
    for (final s in progress.ordered) ?_offer(sessions, [s.step.id], s.step.id),
    for (final sub in progress.tree.subassemblies)
      if (progress.tree.blockOf(sub) case final block when block.length > 1)
        ?_offer(sessions, [
          for (final s in progress.ordered)
            if (block.contains(s.step.id)) s.step.id,
        ], sub.end),
  ];
  return found..sort((a, b) {
    final bySessions = b.sessionsSaved.compareTo(a.sessionsSaved);
    if (bySessions != 0) return bySessions;
    final bySteps = b.advanced.length.compareTo(a.advanced.length);
    if (bySteps != 0) return bySteps;
    return progress.numberOf(a.end).compareTo(progress.numberOf(b.end));
  });
}

/// [offers] without those [refused], nor a second one on the same steps.
List<MountFirst> offersLeft(
  List<MountFirst> offers,
  bool Function(MountFirst offer) refused,
) {
  final taken = <int>{};
  final left = <MountFirst>[];
  for (final offer in offers) {
    if (refused(offer) || offer.steps.any(taken.contains)) continue;
    taken.addAll(offer.steps);
    left.add(offer);
  }
  return left;
}

MountFirst? _offer(SessionProgress sessions, List<int> steps, int end) {
  final progress = sessions.progress;
  if (steps.any(progress.isDone) ||
      progress.fittedOn(end).any(progress.isDone)) {
    return null;
  }
  final parts = [for (final id in steps) ...progress.partsOf(id)];
  // A part without a colour (a window) would have to be masked.
  if (parts.any((p) => p.colours.isEmpty)) return null;
  final colours = [for (final id in steps) ...progress.placementsOf(id)];
  if (colours.any((c) => c.isPainted)) return null;
  final before = [
    for (final c in colours)
      if (progress.paintAfterOf(c) == null) c,
  ];
  final swatches = {for (final c in colours) c.swatchId};
  if (before.isEmpty || swatches.length != 1) return null;
  // A mark without a part: of the same colour and already painted after, or
  // something else has to be painted there first.
  for (final id in steps) {
    for (final m in progress.marksOf(id)) {
      if (progress.isLooseMark(m) &&
          (m.swatchId != swatches.single ||
              progress.markPaintAfterOf(m) == null)) {
        return null;
      }
    }
  }

  final plan = sessions.plan;
  final changed = sessionPlanOf(
    progress,
    reviews: sessions.reviews,
    memory: sessions.memory,
    paintAfter: {for (final c in before) c.id: end},
  );
  final was = _assembledIn(plan), now = _assembledIn(changed);
  if (changed.loop.isNotEmpty ||
      changed.sessions.length > plan.sessions.length ||
      was.entries.any((e) => now[e.key]! > e.value)) {
    return null;
  }
  final advanced = {
    for (final MapEntry(key: id, value: number) in was.entries)
      if (now[id]! < number) id,
  };
  if (advanced.isEmpty && changed.sessions.length == plan.sessions.length) {
    return null;
  }
  // Where it goes, when that session exists and is not behind.
  final session = plan.sessions.whereType<AssemblySession>().firstWhere(
    (s) =>
        s.number == was[end] ||
        s.number >= now[end]! && !sessions.isFinished(s),
  );
  return MountFirst(
    steps: steps,
    end: end,
    swatchId: swatches.single,
    placements: {for (final c in before) c.placement.id},
    colours: {for (final c in before) c.id},
    partCount: {for (final p in parts) p.placement.id}.length,
    sessionNumber: session.number,
    sessionsBefore: plan.sessions.length,
    sessionsAfter: changed.sessions.length,
    advanced: advanced,
  );
}

/// Number of the assembly session of each step.
Map<int, int> _assembledIn(SessionPlan plan) => {
  for (final s in plan.sessions.whereType<AssemblySession>())
    for (final id in s.steps) id: s.number,
};
