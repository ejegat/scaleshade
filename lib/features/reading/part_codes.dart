/// Reading the colour codes printed next to the parts (brick 7c).
///
/// On a Platz page, a part's colour is a small black box with a white
/// number, under or beside the part's reference ("C10" over ■8), or tied
/// to the drawing by a thin line with no reference near it. The boxes are
/// found by image analysis, their numbers read on a contact sheet as for the
/// step numbers, and the references among the words of the page. Only the
/// codes of the validated colour table count: they are the closed list.
/// Pure Dart up to the text reader.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'marker_reader.dart';
import 'page_analysis.dart';
import 'step_detection.dart';

/// A colour code read next to the parts: the catalogue code, where it is
/// printed, and the part it goes with (null: a colour for Eric to assign).
class CodeMark {
  const CodeMark({
    required this.code,
    required this.box,
    this.part,
    this.ambiguous = false,
  });

  factory CodeMark.fromJson(Map<String, dynamic> json) {
    final b = (json['box'] as List).cast<num>();
    return CodeMark(
      code: json['code'] as String,
      part: json['part'] as String?,
      ambiguous: json['ambiguous'] as bool? ?? false,
      box: (
        left: b[0].toDouble(),
        top: b[1].toDouble(),
        width: b[2].toDouble(),
        height: b[3].toDouble(),
      ),
    );
  }

  final String code;
  final FracRect box;
  final String? part;

  /// Another part's reference was about as close as [part].
  final bool ambiguous;

  Map<String, dynamic> toJson() => {
    'code': code,
    if (part != null) 'part': part,
    if (ambiguous) 'ambiguous': true,
    'box': [box.left, box.top, box.width, box.height],
  };
}

/// What the reading needs to know of the kit.
class PartCodeRules {
  const PartCodeRules({
    required this.boxHeight,
    required this.labels,
    required this.sprues,
  });

  /// Height of a code box measured on the colour table, as a fraction of
  /// the page height.
  final double boxHeight;

  /// Marks printed in the validated colour table, each with its catalogue
  /// code ("28" → "C28"): the closed list.
  final Map<String, String> labels;

  /// Declared sprues: letter → number of parts. Empty when none is
  /// declared: any letter is then taken.
  final Map<String, int> sprues;

  /// The catalogue code of a printed number ("28" → "C28"); null when the
  /// number is not in the table.
  String? codeOf(int number) => labels['$number'];

  /// Whether a reference can be one of the kit's parts: its letter is a
  /// declared sprue. The number of parts is not checked: it is often
  /// typed roughly, and a real part must not be lost.
  bool isPart(String letter, int number) =>
      number >= 1 &&
      number <= 999 &&
      (sprues.isEmpty || sprues.containsKey(letter));
}

/// A part reference read on the page, in page pixels.
typedef PartLabel = ({String reference, Rect box});

/// A part reference and colour code read as one word ("C833": C8 and a
/// box ■33 stuck to it), with the box found in the word.
typedef StuckMark = ({String part, String code, Rect box});

/// What the image analysis found on a page.
class PartCodeScan {
  const PartCodeScan({
    required this.width,
    required this.height,
    required this.boxes,
    required this.sheet,
    required this.cells,
    required this.shapes,
    required this.labels,
    required this.stuck,
  });

  final int width;
  final int height;

  /// Code boxes found inside the step zones, in pixels.
  final List<Blob> boxes;

  /// Contact sheet of [boxes] (PNG) with its cells and shape guesses; null
  /// when there is no box.
  final Uint8List? sheet;
  final List<Rect> cells;
  final List<int?> shapes;

  /// Part references read in the step zones.
  final List<PartLabel> labels;

  /// References read with a code stuck to them.
  final List<StuckMark> stuck;

  FracRect fraction(Rect r) => (
    left: r.left / width,
    top: r.top / height,
    width: r.width / width,
    height: r.height / height,
  );
}

/// Finds the code boxes and the part references of a page. [words] are the
/// words of the whole page (in pixels), [zones] the step zones on it. Heavy:
/// run it in a background isolate.
PartCodeScan scanPartCodes(
  Uint8List bytes,
  List<ReadWord> words,
  List<FracRect> zones,
  PartCodeRules rules,
) {
  final page = PageBitmap.decode(bytes);
  bool inZones(Rect r) => zones.any(
    (z) => Rect.fromLTWH(
      z.left * page.width,
      z.top * page.height,
      z.width * page.width,
      z.height * page.height,
    ).contains(r.center),
  );
  Rect rectOf(Blob b) => Rect.fromLTRB(
    b.left.toDouble(),
    b.top.toDouble(),
    b.right + 1.0,
    b.bottom + 1.0,
  );

  // Code boxes, wherever their digits or a line break their outline;
  // not inside a word with letters (a bold reference, or a code stuck to
  // one, read below).
  final letterWords = [
    for (final w in words)
      if (RegExp('[A-Za-z]').hasMatch(w.text)) w.box,
  ];
  // A box in a sentence ("assembled in ■6") refers to a step: words of
  // two letters or more, other than part references, right beside it.
  final sentenceWords = [
    for (final w in words)
      if (RegExp('[A-Za-z].*[A-Za-z]').hasMatch(w.text) &&
          !RegExp(r'^[A-Z][0-9OIl]{1,6}$').hasMatch(w.text))
        w.box,
  ];
  bool inSentence(Rect box) => sentenceWords.any((w) {
    final sameLine =
        math.min(w.bottom, box.bottom) - math.max(w.top, box.top) >
        box.height * 0.4;
    final gap = w.left >= box.center.dx
        ? w.left - box.right
        : box.left - w.right;
    return sameLine && gap < box.height * 0.6;
  });
  final boxes = [
    for (final b in findCodeBoxes(page, rules.boxHeight))
      if (inZones(rectOf(b)) &&
          !letterWords.any((w) => w.contains(rectOf(b).center)) &&
          !inSentence(rectOf(b)))
        b,
  ];

  final labels = <PartLabel>[];
  final stuck = <StuckMark>[];
  final h = rules.boxHeight * page.height;
  for (final w in words) {
    if (!inZones(w.box)) continue;
    final text = w.text.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final m = RegExp(r'^([A-Z])([0-9OIl]{1,6})$').firstMatch(text);
    if (m == null) continue;
    final letter = m.group(1)!;
    final digits = m
        .group(2)!
        .replaceAll('O', '0')
        .replaceAll(RegExp('[Il]'), '1');
    // A box among the word's letters: a code stuck to the reference.
    final inside = _boxInWord(page, w.box, h);
    if (inside != null) {
      final split = _split(letter, digits, w.box, inside, rules);
      if (split != null) {
        stuck.add((part: split.part, code: split.code, box: inside));
        continue;
      }
    }
    final n = int.parse(digits);
    if (rules.isPart(letter, n)) {
      labels.add((reference: '$letter$n', box: w.box));
    }
  }

  final sheet = boxes.isEmpty ? null : contactSheet(page, boxes);
  return PartCodeScan(
    width: page.width,
    height: page.height,
    boxes: boxes,
    sheet: sheet?.png,
    cells: sheet?.cells ?? const [],
    shapes: sheet?.shapes ?? const [],
    labels: labels,
    stuck: stuck,
  );
}

/// Ink counts of a page, summed from its top left corner: the ink of any
/// rectangle in four reads.
class _InkSums {
  _InkSums(this.page) : sums = Int32List((page.width + 1) * (page.height + 1)) {
    final w = page.width + 1;
    for (var y = 0; y < page.height; y++) {
      var row = 0;
      for (var x = 0; x < page.width; x++) {
        if (page.isInk(x, y)) row++;
        sums[(y + 1) * w + x + 1] = sums[y * w + x + 1] + row;
      }
    }
  }

  final PageBitmap page;
  final Int32List sums;

  /// Share of ink in a rectangle; outside the page counts as paper.
  double share(int left, int top, int width, int height) {
    if (width <= 0 || height <= 0) return 0;
    final l = left.clamp(0, page.width), t = top.clamp(0, page.height);
    final r = (left + width).clamp(0, page.width);
    final b = (top + height).clamp(0, page.height);
    final w = page.width + 1;
    final ink =
        sums[b * w + r] - sums[t * w + r] - sums[b * w + l] + sums[t * w + l];
    return ink / (width * height);
  }
}

/// The code boxes of a page whose boxes are [boxHeight] high (a fraction
/// of the page height): squares with a fully inked top and bottom edge and
/// sides, and white digits inside. Unlike blobs, they are found even when
/// a digit or a line breaks their outline. A wider box (three digits) is
/// followed to its end.
List<Blob> findCodeBoxes(PageBitmap page, double boxHeight) {
  final measured = boxHeight * page.height;
  if (measured < 8) return const [];
  final ink = _InkSums(page);
  final found = <({int x, int y, int size, double score})>[];
  // The boxes next to the parts are about the size of the table's.
  for (
    var size = (measured * 0.75).round();
    size <= (measured * 1.25).round();
    size++
  ) {
    final edge = math.max(2, size ~/ 10);
    for (var y = 0; y + size <= page.height; y++) {
      for (var x = 0; x + size <= page.width; x++) {
        final top = ink.share(x, y, size, edge);
        if (top < 0.9) continue;
        final bottom = ink.share(x, y + size - edge, size, edge);
        if (bottom < 0.9) continue;
        final all = ink.share(x, y, size, size);
        if (all < 0.5 || all > 0.92) continue;
        final left = ink.share(x, y, edge, size);
        final right = ink.share(x + size - edge, y, edge, size);
        // Digits may eat into the sides, never into the top and bottom.
        if (left < 0.6 && right < 0.6) continue;
        // Digits inside: white in the middle.
        final inside = ink.share(
          x + edge,
          y + edge,
          size - 2 * edge,
          size - 2 * edge,
        );
        if (inside > 0.85) continue;
        // A box stands on paper, not inside a larger box (a step number):
        // little ink just above and just below it.
        final above = ink.share(x, y - edge - 1, size, edge);
        final below = ink.share(x, y + size + 1, size, edge);
        if (above > 0.5 || below > 0.5) continue;
        found.add((
          x: x,
          y: y,
          size: size,
          score: top + bottom + (left + right) / 2,
        ));
      }
    }
  }
  // Best first, larger first on a tie (the whole box rather than a part
  // of it); a window overlapping a kept one is the same box.
  found.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : b.size.compareTo(a.size);
  });
  final kept = <({int x, int y, int size})>[];
  for (final f in found) {
    if (kept.any(
      (k) =>
          f.x < k.x + k.size &&
          k.x < f.x + f.size &&
          f.y < k.y + k.size &&
          k.y < f.y + f.size,
    )) {
      continue;
    }
    kept.add((x: f.x, y: f.y, size: f.size));
  }
  return [
    for (final k in kept)
      _widen(ink, k.x, k.y, k.size, math.max(2, k.size ~/ 10)),
  ];
}

/// A box found at ([x], [y]), widened to the right while its top and bottom
/// edges go on (a code of three digits).
Blob _widen(_InkSums ink, int x, int y, int size, int edge) {
  var right = x + size - 1;
  while (right - x < size * 2 &&
      ink.share(right + 1, y, 1, edge) >= 0.9 &&
      ink.share(right + 1, y + size - edge, 1, edge) >= 0.9) {
    right++;
  }
  return Blob(
    x,
    y,
    right,
    y + size - 1,
    ((right - x + 1) * size * 0.7).round(),
  );
}

/// A code box of height [h] inside the box of a word, if there is one: a
/// square whose top and bottom edges are fully inked and whose inside is
/// mostly ink (white digits on black), which letters never are.
Rect? _boxInWord(PageBitmap page, Rect word, double h) {
  final size = h.round();
  if (size < 6 || word.width < size * 1.5) return null;
  final cy = word.center.dy.round();
  Rect? best;
  var bestInk = 0.0;
  for (var x = word.left.round(); x + size <= word.right.round() + 2; x++) {
    for (var y = cy - size ~/ 2 - 3; y <= cy - size ~/ 2 + 3; y++) {
      final ink = inkShare(page, x, y, size, size);
      if (ink < 0.55 || ink <= bestInk) continue;
      final top = inkShare(page, x + 1, y + 1, size - 2, 1);
      final bottom = inkShare(page, x + 1, y + size - 2, size - 2, 1);
      if (top < 0.85 || bottom < 0.85) continue;
      (best, bestInk) = (
        Rect.fromLTWH(x.toDouble(), y.toDouble(), size * 1.0, size * 1.0),
        ink,
      );
    }
  }
  return best;
}

/// Cuts a word read as one ("C833") where its box begins: the reference
/// before, the code after. Among the possible cuts, one whose reference is
/// a part and whose code is in the table, nearest the box. Null when none.
({String part, String code})? _split(
  String letter,
  String digits,
  Rect word,
  Rect box,
  PartCodeRules rules,
) {
  final chars = 1 + digits.length;
  // Where the box begins, in characters of the word.
  final at = (box.left - word.left) / word.width * chars;
  ({String part, String code})? best;
  var bestDistance = double.infinity;
  for (var k = 1; k < digits.length; k++) {
    final part = int.parse(digits.substring(0, k));
    final code = int.tryParse(digits.substring(k));
    if (code == null || code == 0 || digits[k] == '0') continue;
    final catalogue = rules.codeOf(code);
    if (!rules.isPart(letter, part) || catalogue == null) continue;
    final distance = (k + 1 - at).abs();
    if (distance < bestDistance) {
      (best, bestDistance) = (
        (part: '$letter$part', code: catalogue),
        distance,
      );
    }
  }
  return best;
}

/// The colour codes of a scanned page: the numbers read on its contact
/// sheet ([sheetWords]), kept when they are in the table, each with the
/// part whose reference is printed next to it.
List<CodeMark> codeMarks(
  PartCodeScan scan,
  List<ReadWord> sheetWords,
  PartCodeRules rules,
) {
  final texts = cellTexts(scan.cells, sheetWords);
  final marks = <CodeMark>[];
  for (var i = 0; i < scan.boxes.length; i++) {
    final number =
        parseNumber(texts[i], maxDigits: 3) ??
        (texts[i].trim().isEmpty ? scan.shapes[i] : null);
    if (number == null) continue;
    final code = rules.codeOf(number);
    if (code == null) continue;
    final b = scan.boxes[i];
    final box = Rect.fromLTRB(
      b.left.toDouble(),
      b.top.toDouble(),
      b.right + 1.0,
      b.bottom + 1.0,
    );
    final near = partsNextTo(box, scan.labels);
    final first = near.firstOrNull;
    final second = near.skip(1).firstOrNull;
    marks.add(
      CodeMark(
        code: code,
        box: scan.fraction(box),
        part: first?.label.reference,
        ambiguous:
            first != null &&
            second != null &&
            second.label.reference != first.label.reference &&
            second.gap - first.gap < box.height * 0.3,
      ),
    );
  }
  for (final s in scan.stuck) {
    marks.add(CodeMark(code: s.code, box: scan.fraction(s.box), part: s.part));
  }
  return marks;
}

/// The part whose reference is printed next to a code [box]: right above
/// or below it, or just on its left or right. Null when none is close.
PartLabel? partNextTo(Rect box, List<PartLabel> labels) =>
    partsNextTo(box, labels).firstOrNull?.label;

/// The parts whose reference is printed next to a code [box] (see
/// [partNextTo]), the closest first, with their distance in pixels.
List<({PartLabel label, double gap})> partsNextTo(
  Rect box,
  List<PartLabel> labels,
) {
  final h = box.height;
  final near = <({PartLabel label, double gap})>[];
  for (final label in labels) {
    final l = label.box;
    final overlapX = math.min(l.right, box.right) - math.max(l.left, box.left);
    final overlapY = math.min(l.bottom, box.bottom) - math.max(l.top, box.top);
    double? gap;
    if (overlapX > -h * 0.3) {
      // Above or below, in the same column.
      if (l.bottom <= box.top + h * 0.5) {
        gap = box.top - l.bottom;
        if (gap > h * 1.5) gap = null;
      } else if (l.top >= box.bottom - h * 0.5) {
        gap = l.top - box.bottom;
        if (gap > h * 1.0) gap = null;
      }
    }
    if (gap == null && overlapY > math.min(l.height, h) * 0.4) {
      // On the same line, left or right.
      if (l.right <= box.left + h * 0.3) {
        gap = box.left - l.right;
      } else if (l.left >= box.right - h * 0.3) {
        gap = l.left - box.right;
      }
      if (gap != null && gap > h * 1.2) gap = null;
    }
    if (gap != null) near.add((label: label, gap: gap));
  }
  return near..sort((a, b) => a.gap.compareTo(b.gap));
}
