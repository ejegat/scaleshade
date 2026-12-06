/// Reading of the parts plan (Revell page 5): the part numbers printed on
/// it, and which parts are greyed out (not used in this kit). Pure Dart,
/// run in an isolate; the text is read by ML Kit. Nothing goes through the
/// network.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:image/image.dart' as img;

import 'marker_reader.dart' show ReadWord;
import 'page_analysis.dart';
import 'step_detection.dart' show FracRect;

/// A part number read on the plan, in fractions of the page.
class PlanNumber {
  const PlanNumber({
    required this.number,
    required this.box,
    required this.unused,
  });

  factory PlanNumber.fromJson(List<dynamic> json) => PlanNumber(
    number: json[0] as int,
    box: (
      left: (json[1] as num).toDouble(),
      top: (json[2] as num).toDouble(),
      width: (json[3] as num).toDouble(),
      height: (json[4] as num).toDouble(),
    ),
    unused: json[5] as bool,
  );

  final int number;
  final FracRect box;

  /// Printed on a grey background: a part this kit does not use.
  final bool unused;

  /// Centre of the number on the page.
  ({double x, double y}) get centre =>
      (x: box.left + box.width / 2, y: box.top + box.height / 2);

  PlanNumber withUnused(bool value) =>
      PlanNumber(number: number, box: box, unused: value);

  List<Object> toJson() => [
    number,
    box.left,
    box.top,
    box.width,
    box.height,
    unused,
  ];
}

/// Height of a part number, as a fraction of the page height.
const _minHeight = 0.004;
const _maxHeight = 0.025;

/// The part numbers among the words read on the plan (page pixels): one to
/// three digits, of the size of a part number, not part of a sentence or a
/// title ("PAGE 5", the legend). A number read twice (overlapping tiles)
/// is kept once.
List<({int number, Rect box})> planNumbers(
  List<ReadWord> words, {
  required int width,
  required int height,
}) {
  final found = <({int number, Rect box})>[];
  bool hasLetters(String text) => RegExp('[A-Za-z]').hasMatch(text);
  for (final word in words) {
    final text = word.text.trim().replaceAll(RegExp(r'[.,;:]+$'), '');
    if (!RegExp(r'^\d{1,3}$').hasMatch(text)) continue;
    final number = int.parse(text);
    if (number == 0) continue;
    final box = word.box;
    final h = box.height / height;
    if (h < _minHeight || h > _maxHeight) continue;
    // A word with letters on the same line, close by: "PAGE 5".
    final inSentence = words.any(
      (other) =>
          hasLetters(other.text) &&
          _sameLine(other.box, box) &&
          _gap(other.box, box) < box.height * 2,
    );
    if (inSentence) continue;
    final twice = found.any(
      (f) => f.number == number && f.box.overlaps(box.inflate(box.height / 2)),
    );
    if (!twice) found.add((number: number, box: box));
  }
  return found;
}

bool _sameLine(Rect a, Rect b) {
  final overlap = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
  return overlap > math.min(a.height, b.height) * 0.5;
}

double _gap(Rect a, Rect b) =>
    math.max(0, math.max(a.left, b.left) - math.min(a.right, b.right));

/// Small dots of ink per 1000 px² around a number above which it sits on
/// the grey (stippled) background of unused parts. Measured on Revell
/// 07242: 41 to 85 on grey, at most 14 on white, drawings close by
/// included.
const _greyDots = 25.0;

/// Whether the number in [box] (page pixels) is printed on the grey
/// stippled background of unused parts: many tiny ink dots around it.
bool onGreyBackground(PageBitmap page, Rect box) {
  final h = box.height;
  final x0 = math.max(0, (box.left - h * 1.5).round());
  final x1 = math.min(page.width, (box.right + h * 1.5).round());
  final y0 = math.max(0, (box.top - h).round());
  final y1 = math.min(page.height, (box.bottom + h).round());
  final w = x1 - x0, hh = y1 - y0;
  if (w <= 0 || hh <= 0) return false;
  final seen = Uint8List(w * hh);
  final stack = <int>[];
  var dots = 0;
  for (var y = 0; y < hh; y++) {
    for (var x = 0; x < w; x++) {
      final start = y * w + x;
      if (seen[start] == 1 || !page.isInk(x0 + x, y0 + y)) continue;
      var area = 0;
      seen[start] = 1;
      stack.add(start);
      while (stack.isNotEmpty) {
        final i = stack.removeLast();
        area++;
        final px = i % w, py = i ~/ w;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final nx = px + dx, ny = py + dy;
          if (nx < 0 || ny < 0 || nx >= w || ny >= hh) continue;
          final j = ny * w + nx;
          if (seen[j] == 1 || !page.isInk(x0 + nx, y0 + ny)) continue;
          seen[j] = 1;
          stack.add(j);
        }
      }
      if (area <= 8) dots++;
    }
  }
  return dots / (w * hh) * 1000 >= _greyDots;
}

/// A quarter of the page, enlarged so the small numbers read better.
typedef PlanTile = ({Uint8List png, int left, int top, double scale});

/// The page and its size, cut into four overlapping quarters enlarged
/// twice.
({int width, int height, List<PlanTile> tiles}) planTiles(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) throw const FormatException('Image illisible');
  final tiles = <PlanTile>[];
  final tw = (image.width * 0.56).round(), th = (image.height * 0.56).round();
  for (final top in [0, image.height - th]) {
    for (final left in [0, image.width - tw]) {
      final crop = img.copyCrop(image, x: left, y: top, width: tw, height: th);
      final big = img.copyResize(
        crop,
        width: tw * 2,
        interpolation: img.Interpolation.cubic,
      );
      tiles.add((
        png: img.encodePng(img.grayscale(big)),
        left: left,
        top: top,
        scale: 2,
      ));
    }
  }
  return (width: image.width, height: image.height, tiles: tiles);
}

/// The words read on a tile, put back in page pixels.
List<ReadWord> wordsOnPage(PlanTile tile, List<ReadWord> words) => [
  for (final w in words)
    (
      text: w.text,
      box: Rect.fromLTRB(
        tile.left + w.box.left / tile.scale,
        tile.top + w.box.top / tile.scale,
        tile.left + w.box.right / tile.scale,
        tile.top + w.box.bottom / tile.scale,
      ),
    ),
];

/// The numbers of the plan with their grey background measured, in
/// fractions of the page. Run in an isolate.
List<PlanNumber> measurePlan(
  Uint8List bytes,
  List<({int number, Rect box})> numbers,
) {
  final page = PageBitmap.decode(bytes);
  return [
    for (final n in numbers)
      PlanNumber(
        number: n.number,
        box: (
          left: n.box.left / page.width,
          top: n.box.top / page.height,
          width: n.box.width / page.width,
          height: n.box.height / page.height,
        ),
        unused: onGreyBackground(page, n.box),
      ),
  ]..sort((a, b) => a.number.compareTo(b.number));
}
