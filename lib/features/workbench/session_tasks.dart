/// The tasks left on a kit, for `session_plan.dart` (ergonomics lot 17a,
/// docs/specs_seances.md §4.1): steps to assemble and colours to paint in
/// the active scheme, with what each waits for. Computed, nothing stored.
library;

import '../../core/database/app_database.dart' show ColourMark;
import '../../core/utils/color_distance.dart';
import '../palette/palette_review.dart';
import '../variants/variant_data.dart' show compareSwatches;
import 'kit_progress.dart';
import 'session_plan.dart';

/// Plans the sessions of [progress]. [reviews] gives the colour shown for
/// each swatch (`swatchReviewsProvider`). [isMarkPainted]: marks have
/// nothing to tick until lot 17b, so none is by default.
SessionPlan sessionPlanOf(
  KitProgress progress, {
  required Map<int, SwatchReview> reviews,
  bool Function(ColourMark mark)? isMarkPainted,
}) => planSessions(
  steps: planSteps(progress),
  paints: planPaints(progress, isMarkPainted: isMarkPainted),
  compareColours: lightToDark(reviews),
);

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

/// The steps right before [stepId]: the one it goes on from and the end of
/// each sub-assembly it takes up.
Set<int> _rightBefore(KitProgress progress, int stepId) => {
  ?progress.tree.previousOf(stepId),
  for (final s in progress.tree.takenUpAt(stepId)) s.end,
};

/// The steps not finished, in Eric's order.
///
/// Own assembly order: a sub-assembly moved later than in the manual waits
/// for the step chosen, as a block; moved earlier, it waits for nothing
/// more (decided with Eric on 01/01/2027: waiting would delay it).
List<PlanStep> planSteps(KitProgress progress) {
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
      if (!s.step.isDone)
        PlanStep(
          s.step.id,
          waitsFor: {
            ..._rightBefore(progress, s.step.id),
            ...?chosen[s.step.id],
          }.where((id) => !progress.isDone(id)).toSet(),
        ),
  ];
}

/// The colours not painted: one per placed colour, and one per colour mark
/// whose colour no part of its step has (otherwise the mark is the printed
/// reminder of that part, lot 11). A part still to share out counts in each
/// colour it may take.
///
/// A mark also counts as painted once a step that waited for it is
/// assembled.
List<PlanPaint> planPaints(
  KitProgress progress, {
  bool Function(ColourMark mark)? isMarkPainted,
}) {
  Set<int> left(Iterable<int> ids) => {
    for (final id in ids)
      if (!progress.isDone(id)) id,
  };
  final stepIds = [for (final s in progress.ordered) s.step.id];

  /// The steps fitted right on [after].
  List<int> next(int after) => [
    for (final id in stepIds)
      if (_rightBefore(progress, id).contains(after)) id,
  ];

  /// What a paint after [after] holds back: the steps fitted right on it
  /// or, once it is finished, every step built on it, as `dueOnArrival`
  /// (one in between may have been finished out of order).
  Set<int> blockedAfter(int after) => progress.isDone(after)
      ? left(
          stepIds.where(
            (id) => progress.tree.prerequisitesOf(id).contains(after),
          ),
        )
      : left(next(after));

  final paints = <PlanPaint>[];
  for (final stepId in stepIds) {
    final placed = progress.placementsOf(stepId);
    for (final p in placed) {
      if (p.isPainted) continue;
      final after = progress.paintAfterOf(p);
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
    final onParts = {for (final p in placed) p.swatchId};
    for (final m in progress.marksOf(stepId)) {
      if (onParts.contains(m.swatchId) || (isMarkPainted?.call(m) ?? false)) {
        continue;
      }
      final after = progress.markPaintAfterOf(m);
      final passed = after == null
          ? progress.isDone(stepId)
          : progress.isDone(after) && next(after).any(progress.isDone);
      if (passed) continue;
      paints.add(
        PlanPaint(
          swatchId: m.swatchId,
          stepId: stepId,
          afterStepId: after,
          markId: m.id,
          // Before assembly, a mark is a sub-assembly to paint: it has to
          // be built first.
          waitsFor: left(
            after == null ? _rightBefore(progress, stepId) : [after],
          ),
          blocks: after == null ? {stepId} : blockedAfter(after),
        ),
      );
    }
  }
  return paints;
}
