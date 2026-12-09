/// When a colour is painted (ergonomics lot 6): before assembly, on the
/// sprue, or after a step is assembled. Pure functions, nothing stored here.
library;

/// The step after whose assembly a colour is painted; null when it is
/// painted before assembly (the default).
///
/// [paintAfterStepId] is what is stored ([PlacementColours.paintAfterStepId]
/// or [ColourMarks.paintAfterStepId]); [ownStepId] is the step where the
/// part or mark is placed; [numberOf] gives a step's number, null for a
/// step that is gone. A step that is gone, or that now comes before the
/// placement's step (steps reordered), reads as the placement's step.
int? effectivePaintAfter({
  required int ownStepId,
  required int? paintAfterStepId,
  required int? Function(int stepId) numberOf,
}) {
  if (paintAfterStepId == null) return null;
  final target = numberOf(paintAfterStepId);
  final own = numberOf(ownStepId);
  if (target == null || own == null || target < own) return ownStepId;
  return paintAfterStepId;
}

/// Short French note for a colour painted after assembly, seen from the
/// step where it is placed: « après montage » for that step, « après ét. 6 »
/// for a later one; null when painted before.
String? paintAfterNote({
  required int ownStepId,
  required int? paintAfterStepId,
  required int? Function(int stepId) numberOf,
}) {
  final after = effectivePaintAfter(
    ownStepId: ownStepId,
    paintAfterStepId: paintAfterStepId,
    numberOf: numberOf,
  );
  if (after == null) return null;
  if (after == ownStepId) return 'après montage';
  return 'après ét. ${numberOf(after)}';
}
