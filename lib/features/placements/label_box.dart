/// Finds the box of a printed part reference ("B12", "26" in a circle)
/// around the point Eric touched when placing the part (brick 7e). The box
/// goes in the training export as a `partLabel`.
///
/// Pure Dart on a [PageBitmap], so it runs in a background isolate and in
/// unit tests. Sizes are relative to the page width, so they hold whatever
/// the resolution of the page image.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../reading/page_analysis.dart';

/// A box in fractions of the page (0 to 1).
typedef LabelBox = ({double left, double top, double width, double height});

/// Half the side of the square searched around the touch, page widths.
const _window = 0.05;

/// How far from the touch the reference may start, page widths.
const _reach = 0.015;

/// [findLabelBox] on a page image file's bytes (JPEG or PNG).
LabelBox? findLabelBoxInImage(Uint8List bytes, double x, double y) =>
    findLabelBox(PageBitmap.decode(bytes), x, y);

/// The box of the printed reference at [x], [y] (fractions of the page);
/// null when no character-sized ink is near the touch.
LabelBox? findLabelBox(PageBitmap page, double x, double y) {
  final w = page.width;
  final px = x * w;
  final py = y * page.height;
  final half = (_window * w).round();
  final left = math.max(0, px.round() - half);
  final top = math.max(0, py.round() - half);
  final right = math.min(page.width - 1, px.round() + half);
  final bottom = math.min(page.height - 1, py.round() + half);
  final pieces = _inkPieces(page, left, top, right, bottom);

  // Characters: small ink pieces, clear of the window's border (a piece
  // that reaches it is a line of the drawing).
  final minSide = 0.004 * w;
  final maxSide = 0.035 * w;
  bool isChar(_Piece p) =>
      !p.touchesBorder &&
      p.height >= minSide &&
      p.height <= maxSide &&
      p.width <= maxSide * 1.5 &&
      p.area >= 6;
  // A colour mark printed next to the reference (white number on a black
  // box) is not part of it; a touch on one is not on a reference.
  final filled = [
    for (final p in pieces)
      if (_isFilledBox(page, p)) p,
  ];
  if (filled.any((f) => f.distanceTo(px, py) == 0)) return null;
  final chars = [
    for (final p in pieces)
      if (isChar(p) && !filled.contains(p)) p,
  ];
  if (chars.isEmpty) return null;

  // The character touched, else the nearest one within reach.
  _Piece? seed;
  var best = _reach * w;
  for (final c in chars) {
    final d = c.distanceTo(px, py);
    if (d <= best) {
      best = d;
      seed = c;
    }
  }
  if (seed == null) return null;

  // Grows the box with the characters on the same line, close enough to
  // belong to the same reference, and with what sits inside it or frames it
  // (a number in a circle).
  var box = _Box.of(seed);
  final used = {seed};
  var grew = true;
  while (grew) {
    grew = false;
    for (final c in chars) {
      if (used.contains(c)) continue;
      if (_belongs(box, c, seed.height.toDouble())) {
        box = box.union(_Box.of(c));
        used.add(c);
        grew = true;
      }
    }
  }
  if (box.width > maxSide * 3 || box.height > maxSide * 1.5) return null;

  final pad = math.max(2.0, 0.15 * math.min(box.width, box.height));
  final l = math.max(0.0, box.left - pad);
  final t = math.max(0.0, box.top - pad);
  final r = math.min(page.width.toDouble(), box.right + 1 + pad);
  final b = math.min(page.height.toDouble(), box.bottom + 1 + pad);
  return (
    left: l / page.width,
    top: t / page.height,
    width: (r - l) / page.width,
    height: (b - t) / page.height,
  );
}

/// A dark box with a white number: ink along its four sides and in its four
/// corners, which no character has (a "C" is open, a "D" or a "B" rounded,
/// an "E" or an "H" open on one side), at least character-sized.
bool _isFilledBox(PageBitmap page, _Piece p) {
  if (p.touchesBorder) return false;
  if (p.height < 0.01 * page.width || p.width < 0.6 * p.height) return false;
  final blob = Blob(p.left, p.top, p.right, p.bottom, p.area);
  if (edgeInk(page, blob).any((share) => share < 0.8)) return false;
  final side = math.max(2, (0.15 * math.min(p.width, p.height)).round());
  for (final (x, y) in [
    (p.left, p.top),
    (p.right - side + 1, p.top),
    (p.left, p.bottom - side + 1),
    (p.right - side + 1, p.bottom - side + 1),
  ]) {
    if (inkShare(page, x, y, side, side) < 0.6) return false;
  }
  return true;
}

bool _belongs(_Box box, _Piece c, double charHeight) {
  final cb = _Box.of(c);
  // Inside the box, or a frame around it no more than three times its size.
  if (box.contains(cb)) return true;
  if (cb.contains(box) &&
      cb.width <= box.width * 3 + charHeight &&
      cb.height <= box.height * 3 + charHeight) {
    return true;
  }
  // Same line: overlapping heights, similar size, a small gap.
  final overlap =
      math.min(box.bottom, cb.bottom) - math.max(box.top, cb.top) + 1;
  if (overlap < 0.5 * math.min(box.height, cb.height)) return false;
  if (cb.height < 0.5 * charHeight || cb.height > 1.6 * charHeight) {
    return false;
  }
  final gap = math.max(cb.left - box.right, box.left - cb.right) - 1;
  return gap <= 0.6 * charHeight;
}

class _Box {
  const _Box(this.left, this.top, this.right, this.bottom);

  factory _Box.of(_Piece p) => _Box(p.left, p.top, p.right, p.bottom);

  final int left, top, right, bottom;

  int get width => right - left + 1;
  int get height => bottom - top + 1;

  bool contains(_Box o) =>
      o.left >= left && o.right <= right && o.top >= top && o.bottom <= bottom;

  _Box union(_Box o) => _Box(
    math.min(left, o.left),
    math.min(top, o.top),
    math.max(right, o.right),
    math.max(bottom, o.bottom),
  );
}

class _Piece {
  _Piece(this.left, this.top, this.right, this.bottom, this.area);

  int left, top, right, bottom, area;
  bool touchesBorder = false;

  int get width => right - left + 1;
  int get height => bottom - top + 1;

  /// Distance from a point to the box, 0 inside.
  double distanceTo(double x, double y) {
    final dx = math.max(0.0, math.max(left - x, x - right));
    final dy = math.max(0.0, math.max(top - y, y - bottom));
    return math.sqrt(dx * dx + dy * dy);
  }
}

/// The ink pieces (8-connectivity) of a window of the page, edges included,
/// with the page's ink threshold.
List<_Piece> _inkPieces(
  PageBitmap page,
  int left,
  int top,
  int right,
  int bottom,
) {
  final w = right - left + 1;
  final h = bottom - top + 1;
  final seen = Uint8List(w * h);
  final pieces = <_Piece>[];
  final stack = <int>[];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (seen[i] != 0 || !page.isInk(left + x, top + y)) continue;
      seen[i] = 1;
      final piece = _Piece(x, y, x, y, 0);
      stack.add(i);
      while (stack.isNotEmpty) {
        final j = stack.removeLast();
        final jx = j % w;
        final jy = j ~/ w;
        piece
          ..area += 1
          ..left = math.min(piece.left, jx)
          ..right = math.max(piece.right, jx)
          ..top = math.min(piece.top, jy)
          ..bottom = math.max(piece.bottom, jy);
        if (jx == 0 || jy == 0 || jx == w - 1 || jy == h - 1) {
          piece.touchesBorder = true;
        }
        for (var dy = -1; dy <= 1; dy++) {
          final ny = jy + dy;
          if (ny < 0 || ny >= h) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final nx = jx + dx;
            if (nx < 0 || nx >= w) continue;
            final k = ny * w + nx;
            if (seen[k] != 0 || !page.isInk(left + nx, top + ny)) continue;
            seen[k] = 1;
            stack.add(k);
          }
        }
      }
      pieces.add(
        piece
          ..left += left
          ..right += left
          ..top += top
          ..bottom += top,
      );
    }
  }
  return pieces;
}
