/// The tasks left on a kit, for `session_plan.dart` (ergonomics lot 17a,
/// docs/specs_seances.md §4.1): steps to assemble and colours to paint in
/// the active scheme, with what each waits for. Computed, nothing stored.
library;

import '../../core/utils/color_distance.dart';
import '../palette/palette_review.dart';
import '../variants/variant_data.dart' show compareSwatches;
import 'kit_progress.dart';
import 'session_plan.dart';

/// What was left since the workbench was opened: it keeps its place in the
/// plan once done, so that nothing moves under Eric's finger (lot 17b).
class SessionMemory {
  final steps = <int>{};
  final colours = <int>{};
  final marks = <int>{};

  /// Remembers what is left in [progress].
  void see(KitProgress progress) {
    for (final s in progress.steps) {
      final id = s.step.id;
      if (!s.step.isDone) steps.add(id);
      for (final p in progress.placementsOf(id)) {
        if (!p.isPainted) colours.add(p.id);
      }
      for (final m in progress.marksOf(id)) {
        if (!progress.isMarkDone(m)) marks.add(m.id);
      }
    }
  }
}

/// Plans the sessions of [progress]. [reviews] gives the colour shown for
/// each swatch (`swatchReviewsProvider`). What [memory] holds stays in the
/// plan, done or not. [paintAfter] plans some colours (`PlacedSwatch.id`) as
/// painted after a step instead (lot 17c).
SessionPlan sessionPlanOf(
  KitProgress progress, {
  required Map<int, SwatchReview> reviews,
  SessionMemory? memory,
  Map<int, int> paintAfter = const {},
}) {
  final kept = memory ?? SessionMemory();
  return planSessions(
    steps: planSteps(progress, kept),
    paints: planPaints(progress, kept, paintAfter: paintAfter),
    compareColours: lightToDark(reviews),
  );
}

/// Swatch ids from light to dark; those with no known colour last, by
/// number.
Comparator<int> lightToDark(Map<int, SwatchReview> reviews) => (a, b) {
  final (ra, rb) = (reviews[a], reviews[b]);
  final (ca, cb) = (ra?.color, rb?.color);
  if (ca != null && cb != null) {
    final byLight = lightness(cb).compareTo(lightness(ca));
    if (byLight != 0) return byLight;
  } else if (ca != null || cb != null) {
    return ca != null ? -1 : 1;
  }
  if (ra != null && rb != null) return compareSwatches(ra.swatch, rb.swatch);
  return a.compareTo(b);
};

/// The steps of the plan: not finished, or [kept], in Eric's order.
///
/// Own assembly order: a sub-assembly moved later than in the manual waits
/// for the step chosen, as a block; moved earlier, it waits for nothing
/// more (decided with Eric on 01/01/2027: waiting would delay it).
List<PlanStep> planSteps(KitProgress progress, SessionMemory kept) {
  bool planned(int id) => !progress.isDone(id) || kept.steps.contains(id);
  final chosen = <int, Set<int>>{};
  for (final sub in progress.tree.subassemblies) {
    final after = progress.order.movedAfter(sub);
    if (after == null ||
        progress.numberOf(after) < progress.numberOf(sub.start)) {
      continue;
    }
    final before = progress.tree.prerequisitesOf(after);
    for (final id in progress.tree.blockOf(sub)) {
      // Never what the step chosen needs itself.
      if (!before.contains(id)) chosen.putIfAbsent(id, () => {}).add(after);
    }
  }
  return [
    for (final s in progress.ordered)
      if (planned(s.step.id))
        PlanStep(
          s.step.id,
          waitsFor: {
            ...progress.rightBefore(s.step.id),
            ...?chosen[s.step.id],
          }.where(planned).toSet(),
        ),
  ];
}

/// The colours of the plan, not painted or [kept]: one per placed colour,
/// and one per colour mark without a part ([KitProgress.isLooseMark]). A
/// part still to share out counts in each colour it may take.
List<PlanPaint> planPaints(
  KitProgress progress,
  SessionMemory kept, {
  Map<int, int> paintAfter = const {},
}) {
  bool planned(int id) => !progress.isDone(id) || kept.steps.contains(id);
  Set<int> left(Iterable<int> ids) => ids.where(planned).toSet();
  final stepIds = [for (final s in progress.ordered) s.step.id];

  /// What a paint after [after] holds back: the steps fitted right on it
  /// or, once it is finished, every step built on it, as `dueOnArrival`
  /// (one in between may have been finished out of order).
  Set<int> blockedAfter(int after) => left(
    planned(after)
        ? progress.fittedOn(after)
        : stepIds.where(
            (id) => progress.tree.prerequisitesOf(id).contains(after),
          ),
  );

  final paints = <PlanPaint>[];
  for (final stepId in stepIds) {
    for (final p in progress.placementsOf(stepId)) {
      if (p.isPainted && !kept.colours.contains(p.id)) continue;
      final after = paintAfter[p.id] ?? progress.paintAfterOf(p);
      paints.add(
        PlanPaint(
          swatchId: p.swatchId,
          stepId: stepId,
          afterStepId: after,
          placementId: p.placement.id,
          colourId: p.id,
          waitsFor: left([?after]),
          blocks: after == null ? left([stepId]) : blockedAfter(after),
        ),
      );
    }
    for (final m in progress.marksOf(stepId)) {
      if (!progress.isLooseMark(m) ||
          (progress.isMarkDone(m) && !kept.marks.contains(m.id))) {
        continue;
      }
      final after = progress.markPaintAfterOf(m);
      paints.add(
        PlanPaint(
          swatchId: m.swatchId,
          stepId: stepId,
          afterStepId: after,
          markId: m.id,
          // Before assembly, a mark is a sub-assembly to paint: it has to
          // be built first.
          waitsFor: left(
            after == null ? progress.rightBefore(stepId) : [after],
          ),
          blocks: after == null ? left([stepId]) : blockedAfter(after),
        ),
      );
    }
  }
  return paints;
}
