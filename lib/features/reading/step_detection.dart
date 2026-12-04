/// From step numbers found on the pages to proposed step zones (brick 7a).
///
/// Pure Dart: positions in, zones out, all as fractions of the page.
library;

import 'dart:math' as math;

/// A rectangle as fractions of a page (0 to 1).
typedef FracRect = ({double left, double top, double width, double height});

/// A step number read on a page, with the box it is printed in.
class StepMark {
  const StepMark({
    required this.pageIndex,
    required this.number,
    required this.box,
  });

  /// Position of the page in the manual (0 for the first page).
  final int pageIndex;
  final int number;
  final FracRect box;

  Map<String, Object> toJson() => {
    'number': number,
    'box': [box.left, box.top, box.width, box.height],
  };
}

/// What was found on one page: its step numbers and the frames drawn on it
/// (thin rectangles that may surround a step).
class PageMarks {
  const PageMarks({
    required this.pageIndex,
    required this.marks,
    required this.frames,
  });

  final int pageIndex;
  final List<StepMark> marks;
  final List<FracRect> frames;
}

/// A step the reading proposes, with one zone per page it covers.
class ProposedStep {
  ProposedStep(this.number);

  /// The number printed in the manual.
  final int number;

  /// Zone by page index.
  final Map<int, FracRect> zones = {};
}

/// Result of the step reading over the whole manual.
class StepPlan {
  const StepPlan({
    required this.steps,
    required this.missing,
    required this.ignored,
  });

  /// Steps found, in order.
  final List<ProposedStep> steps;

  /// Numbers between the first and last step found that were not read.
  final List<int> missing;

  /// Numbers read out of order (or twice), left aside.
  final List<StepMark> ignored;
}

/// Builds the proposed steps from the numbers read on every page.
///
/// Numbers are kept in reading order (page, then top to bottom) along the
/// longest increasing run, so a stray number (read twice, or on a decal
/// sheet) does not break the sequence. Each kept number opens a zone that
/// reaches the next number, or the frame around it when the frame holds that
/// step alone. The top of a page before its first number belongs to the
/// step of the previous page.
StepPlan planSteps(List<PageMarks> pages) {
  final ordered = [
    for (final page in pages..sort((a, b) => a.pageIndex - b.pageIndex))
      ...(List.of(page.marks)..sort((a, b) => a.box.top.compareTo(b.box.top))),
  ];
  final kept = _longestIncreasing(ordered);
  final ignored = [
    for (final m in ordered)
      if (!kept.contains(m)) m,
  ];
  final missing = <int>[
    for (var i = 1; i < kept.length; i++)
      for (var n = kept[i - 1].number + 1; n < kept[i].number; n++) n,
  ];

  final steps = <ProposedStep>[];
  ProposedStep? previous;
  for (final page in pages) {
    final marks = [
      for (final m in kept)
        if (m.pageIndex == page.pageIndex) m,
    ];
    if (marks.isEmpty) continue;
    final content = _contentOf(page, marks);
    // Above the first number: the end of the previous page's last step.
    final first = marks.first;
    final above = _topOf(first) - content.top;
    if (previous != null && above > 0.1) {
      previous.zones[page.pageIndex] = (
        left: content.left,
        top: content.top,
        width: content.width,
        height: above,
      );
    }
    for (var i = 0; i < marks.length; i++) {
      final mark = marks[i];
      final step = ProposedStep(mark.number);
      final frame = _ownFrame(page, mark, marks, content);
      if (frame != null) {
        step.zones[page.pageIndex] = frame;
      } else {
        final top = math.max(content.top, _topOf(mark));
        final bottom = i + 1 < marks.length
            ? _topOf(marks[i + 1])
            : content.top + content.height;
        step.zones[page.pageIndex] = (
          left: content.left,
          top: top,
          width: content.width,
          height: math.max(0.02, bottom - top),
        );
      }
      steps.add(step);
      previous = step;
    }
  }
  return StepPlan(steps: steps, missing: missing, ignored: ignored);
}

/// Top of a step's zone: a little above its number.
double _topOf(StepMark mark) =>
    math.max(0, mark.box.top - mark.box.height * 0.5);

/// The page's content: the largest frame around the numbers (the border
/// many manuals draw around each page), or the page with a small margin.
FracRect _contentOf(PageMarks page, List<StepMark> marks) {
  FracRect? best;
  for (final f in page.frames) {
    if (!marks.every((m) => _containsCentre(f, m.box))) continue;
    if (best == null || f.width * f.height > best.width * best.height) {
      best = f;
    }
  }
  return best ?? (left: 0.02, top: 0.02, width: 0.96, height: 0.96);
}

/// A frame drawn around this step only: the number sits in its top left
/// corner and no other number is inside.
FracRect? _ownFrame(
  PageMarks page,
  StepMark mark,
  List<StepMark> marks,
  FracRect content,
) {
  for (final f in page.frames) {
    if (f == content) continue;
    if (!_containsCentre(f, mark.box)) continue;
    final nearCorner =
        mark.box.left - f.left < 0.08 && mark.box.top - f.top < 0.06;
    final alone = marks.every(
      (other) => other == mark || !_containsCentre(f, other.box),
    );
    if (nearCorner && alone) return f;
  }
  return null;
}

bool _containsCentre(FracRect outer, FracRect inner) {
  final x = inner.left + inner.width / 2;
  final y = inner.top + inner.height / 2;
  return x >= outer.left &&
      x <= outer.left + outer.width &&
      y >= outer.top &&
      y <= outer.top + outer.height;
}

/// Longest run of strictly increasing numbers, keeping reading order.
List<StepMark> _longestIncreasing(List<StepMark> marks) {
  if (marks.isEmpty) return const [];
  final length = List<int>.filled(marks.length, 1);
  final previous = List<int>.filled(marks.length, -1);
  for (var i = 0; i < marks.length; i++) {
    for (var j = 0; j < i; j++) {
      if (marks[j].number < marks[i].number && length[j] + 1 > length[i]) {
        length[i] = length[j] + 1;
        previous[i] = j;
      }
    }
  }
  var end = 0;
  for (var i = 1; i < marks.length; i++) {
    if (length[i] > length[end]) end = i;
  }
  final run = <StepMark>[];
  for (var i = end; i >= 0; i = previous[i]) {
    run.add(marks[i]);
  }
  return run.reversed.toList();
}
