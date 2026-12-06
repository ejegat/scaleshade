/// Steps drawn in frames, numbered with outlined digits (Revell).
///
/// A Revell page is a grid: the page border and the lines between steps
/// are one piece of ink, so the steps are found as the white cells of the
/// grid. A cell is a step when an outlined number ("7" drawn as a contour,
/// white inside) stands in its top left corner. The number's contour is
/// filled to give a plain digit, which the text reader reads far better;
/// a number not read is taken from the order of the frames, "à vérifier".
/// Pure Dart up to the text reader.
library;

import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:image/image.dart' as img;

import 'marker_reader.dart';
import 'page_analysis.dart';
import 'step_detection.dart';

/// A cell of a page's grid holding a step number.
class StepFrame {
  const StepFrame({required this.frame, required this.number});

  /// The cell, in pixels.
  final Blob frame;

  /// The outlined number in its corner, in pixels.
  final Rect number;
}

/// What the image analysis found on a framed page, ready to be read.
class FramedScan {
  const FramedScan({
    required this.width,
    required this.height,
    required this.steps,
    required this.sheet,
    required this.cells,
    this.singles = const [],
  });

  final int width;
  final int height;

  /// Step frames in reading order (rows, then left to right).
  final List<StepFrame> steps;

  /// Contact sheet (PNG) of the filled numbers, one cell per step, in the
  /// same order; null when there is no step on the page.
  final Uint8List? sheet;
  final List<Rect> cells;

  /// Each number alone on its own image (PNG), same order as [steps]: a
  /// second chance for a number the reader missed on the sheet.
  final List<Uint8List> singles;

  FracRect fraction(Rect r) => (
    left: r.left / width,
    top: r.top / height,
    width: r.width / width,
    height: r.height / height,
  );

  FracRect frameOf(Blob b) => fraction(
    Rect.fromLTRB(b.left * 1.0, b.top * 1.0, b.right + 1.0, b.bottom + 1.0),
  );
}

/// Smallest cell taken for a step frame, in fractions of the page.
const _minCellWidth = 0.12;
const _minCellHeight = 0.05;

/// Height of an outlined step number, in fractions of the page height.
const _minNumberHeight = 0.016;
const _maxNumberHeight = 0.05;

/// Size of the contact sheet's cells and of the digits in them, in pixels.
const _sheetCellWidth = 300;
const _sheetCellHeight = 160;
const _sheetDigitHeight = 96;
const _sheetColumns = 5;

/// Finds the step frames of a page and builds the contact sheet of their
/// numbers. Heavy: run it in a background isolate.
FramedScan scanFramedPage(Uint8List bytes) {
  final page = PageBitmap.decode(bytes);
  final ink = findBlobs(page);
  final cells = [
    for (final c in findBlobs(page, minArea: 2000, paper: true))
      if (_isCell(page, c)) c,
  ];
  final found = <StepFrame>[];
  for (final cell in cells) {
    if (_numberIn(page, cell, ink) case (:final box, :final lineY)) {
      // The step starts at the line above its number: a frame wrapped
      // around another one (an "L") keeps its own part only.
      found.add(
        StepFrame(
          frame: Blob(cell.left, lineY, cell.right, cell.bottom, cell.area),
          number: box,
        ),
      );
    }
  }
  // A box drawn inside a step (a detail view) is not a step.
  bool nested(Blob f) => found.any(
    (o) =>
        o.frame != f &&
        o.frame.width * o.frame.height > f.width * f.height &&
        o.frame.contains((f.left + f.right) / 2, (f.top + f.bottom) / 2),
  );
  final steps = [
    for (final f in _readingOrder([for (final s in found) s.frame]))
      if (!nested(f)) found.firstWhere((s) => s.frame == f),
  ];
  if (steps.isEmpty) {
    return FramedScan(
      width: page.width,
      height: page.height,
      steps: const [],
      sheet: null,
      cells: const [],
    );
  }
  final sheet = _numberSheet(page, [for (final s in steps) s.number]);
  return FramedScan(
    width: page.width,
    height: page.height,
    steps: steps,
    sheet: sheet.png,
    cells: sheet.cells,
    singles: sheet.singles,
  );
}

/// Whether a patch of paper may be a step's frame: large and off the
/// page's margin. Its number, tucked in a corner, tells it is one.
bool _isCell(PageBitmap page, Blob c) =>
    c.left > 0 &&
    c.top > 0 &&
    c.right < page.width - 1 &&
    c.bottom < page.height - 1 &&
    c.width >= _minCellWidth * page.width &&
    c.height >= _minCellHeight * page.height &&
    // Drawings take some of the frame, never most of it.
    c.density >= 0.25;

/// Cells by rows (tops less than a twentieth of the page apart), then left
/// to right.
List<Blob> _readingOrder(List<Blob> cells) {
  final byTop = [...cells]..sort((a, b) => a.top.compareTo(b.top));
  final rows = <List<Blob>>[];
  for (final c in byTop) {
    if (rows.isNotEmpty && c.top - rows.last.first.top < 120) {
      rows.last.add(c);
    } else {
      rows.add([c]);
    }
  }
  return [
    for (final row in rows) ...(row..sort((a, b) => a.left.compareTo(b.left))),
  ];
}

/// The outlined number in a corner of a [cell], under a line of ink and
/// right of another: its digits, one to three tall, narrow outlines side
/// by side, and the height of the line above. Null when there is none.
({Rect box, int lineY})? _numberIn(PageBitmap page, Blob cell, List<Blob> ink) {
  final minH = _minNumberHeight * page.height;
  final maxH = _maxNumberHeight * page.height;
  // Digits whose contours touch ("21") make one wider mark.
  bool isDigit(Blob b, {bool touching = false}) =>
      b.height >= minH &&
      b.height <= maxH &&
      b.width <= b.height * (touching ? 1.6 : 0.75) &&
      b.density < 0.6;
  final reach = (0.03 * page.height).round();
  // The line above a digit: a row inked from a little left of it to well
  // past it.
  int? lineAbove(Blob b) {
    final from = b.left - b.height ~/ 3;
    final width = b.height * 2;
    for (var y = b.top - 1; y >= math.max(0, b.top - reach); y--) {
      if (inkShare(page, from, y, width, 1) >= 0.9) return y;
    }
    return null;
  }

  bool lineLeft(Blob b) {
    for (var x = b.left - 1; x >= math.max(0, b.left - reach); x--) {
      if (inkShare(page, x, b.top, 1, b.height) >= 0.9) return true;
    }
    return false;
  }

  final candidates = [
    for (final b in ink)
      if (b.left >= cell.left &&
          b.top >= cell.top &&
          b.right <= cell.right &&
          b.bottom <= cell.bottom &&
          b.left - cell.left < 0.06 * page.width &&
          isDigit(b, touching: true))
        b,
  ]..sort((a, b) => a.left.compareTo(b.left));
  // The first digit from the left: the line beside a "0" may be the
  // contour of the "1" before it.
  for (final first in candidates) {
    final lineY = lineAbove(first);
    if (lineY == null || !lineLeft(first)) continue;
    final digits = [first];
    final row = [
      for (final b in candidates)
        if (b.left > first.left) b,
    ]..sort((a, b) => a.left.compareTo(b.left));
    for (final b in row) {
      final last = digits.last;
      final h = last.height;
      if (digits.length == 3) break;
      if (!isDigit(b)) continue;
      if ((b.top - last.top).abs() > h * 0.25 ||
          (b.height - h).abs() > h * 0.25 ||
          b.left - last.right > h * 0.5) {
        continue;
      }
      digits.add(b);
    }
    final box = _boxOf(digits);
    if (_isOutlined(page, box)) return (box: box, lineY: lineY);
  }
  return null;
}

Rect _boxOf(List<Blob> digits) => Rect.fromLTRB(
  digits.map((d) => d.left).reduce(math.min) * 1.0,
  digits.map((d) => d.top).reduce(math.min) * 1.0,
  digits.map((d) => d.right).reduce(math.max) + 1.0,
  digits.map((d) => d.bottom).reduce(math.max) + 1.0,
);

/// Whether the marks in [box] are outlined: white inside, their filled
/// copy holds much more ink than their contour.
bool _isOutlined(PageBitmap page, Rect box) {
  // An outlined digit is white inside: its filled copy holds much more
  // ink than its contour.
  final filled = fillOutlines(page, box);
  var inked = 0, contour = 0;
  for (var y = 0; y < filled.height; y++) {
    for (var x = 0; x < filled.width; x++) {
      if (filled.ink[y * filled.width + x] == 1) inked++;
      if (page.isInk(filled.left + x, filled.top + y)) contour++;
    }
  }
  return inked > contour * 1.6;
}

/// A copy of [box] where outlined shapes are filled: a contour and the
/// white it closes off are ink; the hole of a digit ("0", "8", "9"),
/// closed off by a second contour inside the first, stays white.
({int left, int top, int width, int height, Uint8List ink}) fillOutlines(
  PageBitmap page,
  Rect box,
) {
  final left = math.max(0, box.left.floor() - 2);
  final top = math.max(0, box.top.floor() - 2);
  final right = math.min(page.width, box.right.ceil() + 2);
  final bottom = math.min(page.height, box.bottom.ceil() + 2);
  final w = right - left, h = bottom - top;
  // Patches of ink and of paper, then how deep each lies: the paper
  // around is 0, the contour 1, the white inside it 2, a hole's contour 3,
  // the hole 4.
  final label = Int32List(w * h)..fillRange(0, w * h, -1);
  final isInk = <bool>[];
  final depth = <int>[];
  final queue = Queue<int>();
  for (var start = 0; start < w * h; start++) {
    if (label[start] >= 0) continue;
    final id = isInk.length;
    final inked = page.isInk(left + start % w, top + start ~/ w);
    isInk.add(inked);
    depth.add(-1);
    label[start] = id;
    queue.add(start);
    while (queue.isNotEmpty) {
      final i = queue.removeFirst();
      final x = i % w, y = i ~/ w;
      for (final (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]) {
        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
        final j = ny * w + nx;
        if (label[j] >= 0) continue;
        if (page.isInk(left + nx, top + ny) != inked) continue;
        label[j] = id;
        queue.add(j);
      }
    }
  }
  // Neighbouring patches, then depths from the paper at the copy's edge.
  final next = List.generate(isInk.length, (_) => <int>{});
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final a = label[y * w + x];
      if (x + 1 < w && label[y * w + x + 1] != a) {
        next[a].add(label[y * w + x + 1]);
        next[label[y * w + x + 1]].add(a);
      }
      if (y + 1 < h && label[(y + 1) * w + x] != a) {
        next[a].add(label[(y + 1) * w + x]);
        next[label[(y + 1) * w + x]].add(a);
      }
    }
  }
  final patches = Queue<int>();
  for (var x = 0; x < w; x++) {
    for (final i in [x, (h - 1) * w + x]) {
      final id = label[i];
      if (!isInk[id] && depth[id] < 0) {
        depth[id] = 0;
        patches.add(id);
      }
    }
  }
  for (var y = 0; y < h; y++) {
    for (final i in [y * w, y * w + w - 1]) {
      final id = label[i];
      if (!isInk[id] && depth[id] < 0) {
        depth[id] = 0;
        patches.add(id);
      }
    }
  }
  while (patches.isNotEmpty) {
    final id = patches.removeFirst();
    for (final n in next[id]) {
      if (depth[n] >= 0) continue;
      depth[n] = depth[id] + 1;
      patches.add(n);
    }
  }
  final out = Uint8List(w * h);
  for (var i = 0; i < w * h; i++) {
    final d = depth[label[i]];
    if (d > 0 && d % 4 != 0) out[i] = 1;
  }
  return (left: left, top: top, width: w, height: h, ink: out);
}

/// The filled [numbers] laid out on a contact sheet, one per cell.
({Uint8List png, List<Rect> cells, List<Uint8List> singles}) _numberSheet(
  PageBitmap page,
  List<Rect> numbers,
) {
  // White all round: the text reader skips marks too near an edge.
  const margin = 60;
  final rows = (numbers.length + _sheetColumns - 1) ~/ _sheetColumns;
  img.Image blank(int w, int h) =>
      img.Image(width: w, height: h, numChannels: 1)
        ..clear(img.ColorRgb8(255, 255, 255));
  final sheet = blank(
    _sheetCellWidth * math.min<int>(_sheetColumns, numbers.length) + 2 * margin,
    _sheetCellHeight * rows + 2 * margin,
  );
  final cells = <Rect>[];
  final singles = <Uint8List>[];
  for (final (i, box) in numbers.indexed) {
    final filled = fillOutlines(page, box);
    final scale = _sheetDigitHeight / box.height;
    final w = math.min(_sheetCellWidth - 20, (filled.width * scale).round());
    final h = (filled.height * scale).round();
    void draw(img.Image target, int ox, int oy) {
      for (var y = 0; y < h; y++) {
        final sy = math.min(filled.height - 1, (y / scale).floor());
        for (var x = 0; x < w; x++) {
          final sx = math.min(filled.width - 1, (x / scale).floor());
          if (filled.ink[sy * filled.width + sx] == 1) {
            target.setPixelR(ox + x, oy + y, 0);
          }
        }
      }
    }

    final x0 = margin + (i % _sheetColumns) * _sheetCellWidth;
    final y0 = margin + (i ~/ _sheetColumns) * _sheetCellHeight;
    draw(
      sheet,
      x0 + (_sheetCellWidth - w) ~/ 2,
      y0 + (_sheetCellHeight - h) ~/ 2,
    );
    cells.add(
      Rect.fromLTWH(
        x0.toDouble(),
        y0.toDouble(),
        _sheetCellWidth * 1.0,
        _sheetCellHeight * 1.0,
      ),
    );
    // The same number alone, for a second reading when the sheet's misses
    // it.
    final single = blank(w + 2 * margin, h + 2 * margin);
    draw(single, margin, margin);
    singles.add(img.encodePng(single));
  }
  return (png: img.encodePng(sheet), cells: cells, singles: singles);
}

/// The step frames of a page with the numbers read on its contact sheet
/// ([sheetWords]): null where no number was read.
List<({FracRect frame, FracRect box, int? number})> framedMarks(
  FramedScan scan,
  List<ReadWord> sheetWords,
) {
  final texts = cellTexts(scan.cells, sheetWords);
  return [
    for (final (i, s) in scan.steps.indexed)
      (
        frame: scan.frameOf(s.frame),
        box: scan.fraction(s.number),
        number: parseStepNumber(texts[i]),
      ),
  ];
}

/// The step number read on a number's own image ([words]); null when
/// none.
int? singleNumber(List<ReadWord> words) =>
    parseStepNumber(words.map((w) => w.text).join());

/// One page of framed steps, as read.
typedef FramedPage = ({
  int pageIndex,
  List<({FracRect frame, FracRect box, int? number})> frames,
});

/// Builds the proposed steps from the frames of every page: each frame is
/// a step, its zone the frame. Numbers read out of order (or twice) are
/// left aside, with their frame; a number not read is taken from its
/// neighbours when the order allows a single one ("7", "", "9" → 8).
StepPlan planFramedSteps(List<FramedPage> pages) {
  final sorted = [...pages]..sort((a, b) => a.pageIndex - b.pageIndex);
  // First the numbers read, each page's in their order, to find the run
  // that holds.
  final read = [
    for (final page in sorted)
      for (final f in _byNumber(page.frames))
        if (f.number != null)
          StepMark(pageIndex: page.pageIndex, number: f.number!, box: f.box),
  ];
  final kept = longestIncreasing(read);
  bool isKept(int pageIndex, FracRect box) =>
      kept.any((m) => m.pageIndex == pageIndex && m.box == box);
  // Then every frame, a number left aside counting as not read: a "1" read
  // "11" goes back to its place in the page.
  final all = [
    for (final page in sorted)
      for (final f in _byNumber([
        for (final f in page.frames)
          (
            frame: f.frame,
            box: f.box,
            number: f.number != null && isKept(page.pageIndex, f.box)
                ? f.number
                : null,
          ),
      ]))
        (
          pageIndex: page.pageIndex,
          frame: f.frame,
          box: f.box,
          number: f.number,
          aside:
              page.frames.any((o) => o.box == f.box && o.number != null) &&
              f.number == null,
        ),
  ];
  final numbers = [for (final f in all) f.number];
  // Frames without a number: counted on from the last number before them,
  // as long as that stays under the next one. A number left aside only
  // takes a place between two numbers (not a repeat at the end, like a
  // decal view numbered as the last step).
  for (var i = 0; i < all.length; i++) {
    if (numbers[i] != null) continue;
    int? before;
    for (var j = i - 1; j >= 0 && before == null; j--) {
      before = numbers[j];
    }
    int? after;
    for (var j = i + 1; j < all.length && after == null; j++) {
      after = all[j].number;
    }
    if (all[i].aside && after == null) continue;
    final guess = before == null
        ? (after != null && after > 1 ? after - 1 : null)
        : before + 1;
    if (guess != null && (after == null || guess < after)) numbers[i] = guess;
  }
  final steps = <ProposedStep>[];
  final ignored = <StepMark>[];
  for (final (i, f) in all.indexed) {
    final n = numbers[i];
    if (n != null) {
      steps.add(ProposedStep(n)..zones[f.pageIndex] = f.frame);
    } else if (f.aside) {
      ignored.add(
        read.firstWhere((m) => m.pageIndex == f.pageIndex && m.box == f.box),
      );
    }
  }
  final found = {for (final s in steps) s.number};
  final missing = [
    if (steps.isNotEmpty)
      for (var n = steps.first.number; n < steps.last.number; n++)
        if (!found.contains(n)) n,
  ];
  return StepPlan(steps: steps, missing: missing, ignored: ignored);
}

/// The frames of a page in reading order, those whose number was read put
/// in the order of their numbers: steps one above the other in a column
/// come before the next column's.
List<T> _byNumber<T extends ({FracRect frame, FracRect box, int? number})>(
  List<T> frames,
) {
  final read = [
    for (final f in frames)
      if (f.number != null) f,
  ]..sort((a, b) => a.number!.compareTo(b.number!));
  var k = 0;
  return [for (final f in frames) f.number == null ? f : read[k++]];
}
