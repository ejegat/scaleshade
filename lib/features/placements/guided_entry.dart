/// Rules of the guided entry on the placement screen (brick 7d-2): colours
/// pre-selected for a part from the marks near it, marks with no part, size
/// of a new mark. Plain computations, nothing stored.
library;

import 'dart:math';

import '../../core/database/app_database.dart' show ColourMark, ColourTableRow;
import 'placement_repository.dart';

/// Distance under which a colour mark counts as "near" a part, as a fraction
/// of the page width. To be tuned with use (spec 7, §11).
const nearDistance = 0.08;

/// Size of a mark when nothing was measured: fractions of the page.
const defaultMarkSize = (width: 0.025, height: 0.018);

/// Distance between a point and the centre of a mark, in page widths
/// ([pageRatio] = width / height of the page).
double distanceToMark(
  ({double x, double y}) point,
  ColourMark mark,
  double pageRatio,
) {
  final dx = mark.left + mark.width / 2 - point.x;
  final dy = (mark.top + mark.height / 2 - point.y) / pageRatio;
  return sqrt(dx * dx + dy * dy);
}

/// Swatches of the marks near a part's point on a page of a step: the
/// colours pre-selected for the part.
Set<int> nearSwatches({
  required int stepId,
  required int pageId,
  required ({double x, double y}) point,
  required Iterable<ColourMark> marks,
  required double pageRatio,
}) => {
  for (final m in marks)
    if (m.stepId == stepId &&
        m.pageId == pageId &&
        distanceToMark(point, m, pageRatio) <= nearDistance)
      m.swatchId,
};

/// Marks of a step whose colour no part of the step has: "à vérifier"
/// (painting on a sub-assembly, a detail of the drawing), never blocking.
List<ColourMark> marksWithoutPart(
  Iterable<ColourMark> stepMarks,
  Iterable<PlacedPart> stepParts,
) {
  final used = {
    for (final p in stepParts)
      for (final c in p.colours) c.swatchId,
  };
  return [
    for (final m in stepMarks)
      if (!used.contains(m.swatchId)) m,
  ];
}

/// Size of a new mark of [swatchId]: the marker measured in the colour table
/// (brick 7b) for that swatch, else the usual size of the table's markers,
/// else [defaultMarkSize].
({double width, double height}) markSizeFor(
  int swatchId,
  Iterable<ColourTableRow> rows,
) {
  final measured = [
    for (final r in rows)
      if (r.width case final w? when w > 0)
        if (r.height case final h? when h > 0) (row: r, width: w, height: h),
  ];
  for (final m in measured) {
    if (m.row.swatchId == swatchId) return (width: m.width, height: m.height);
  }
  if (measured.isEmpty) return defaultMarkSize;
  double median(List<double> values) {
    values.sort();
    return values[values.length ~/ 2];
  }

  return (
    width: median([for (final m in measured) m.width]),
    height: median([for (final m in measured) m.height]),
  );
}
