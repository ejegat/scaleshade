/// Image analysis of a manual page for the automatic reading (brick 7):
/// grey levels, ink threshold (Otsu), ink blobs, filled boxes and frames.
///
/// Pure Dart with the `image` package, so it runs in a background isolate
/// and in unit tests. Positions are in pixels of the analysed image; callers
/// turn them into fractions of the page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A page as grey levels (0 black … 255 white) with its ink threshold.
class PageBitmap {
  PageBitmap(this.width, this.height, this.grey)
    : threshold = otsuThreshold(grey);

  /// Decodes a JPEG or PNG page.
  factory PageBitmap.decode(Uint8List bytes) {
    final image = img.decodeImage(bytes);
    if (image == null) throw const FormatException('Image illisible');
    return PageBitmap.fromImage(image);
  }

  factory PageBitmap.fromImage(img.Image image) {
    final grey = Uint8List(image.width * image.height);
    var i = 0;
    for (final p in image) {
      grey[i++] = img.getLuminanceRgb(p.r, p.g, p.b).round().clamp(0, 255);
    }
    return PageBitmap(image.width, image.height, grey);
  }

  final int width;
  final int height;
  final Uint8List grey;

  /// Grey level under which a pixel is ink.
  final int threshold;

  bool isInk(int x, int y) => grey[y * width + x] < threshold;
}

/// Otsu's threshold: the grey level that best separates ink from paper.
int otsuThreshold(Uint8List grey) {
  final histogram = List<int>.filled(256, 0);
  for (final g in grey) {
    histogram[g]++;
  }
  final total = grey.length;
  var sumAll = 0.0;
  for (var i = 0; i < 256; i++) {
    sumAll += i * histogram[i];
  }
  var sumBack = 0.0;
  var weightBack = 0;
  var best = 0.0;
  var threshold = 128;
  for (var t = 0; t < 256; t++) {
    weightBack += histogram[t];
    if (weightBack == 0) continue;
    final weightFore = total - weightBack;
    if (weightFore == 0) break;
    sumBack += t * histogram[t];
    final meanBack = sumBack / weightBack;
    final meanFore = (sumAll - sumBack) / weightFore;
    final between =
        weightBack * weightFore * (meanBack - meanFore) * (meanBack - meanFore);
    if (between > best) {
      best = between;
      threshold = t + 1;
    }
  }
  return threshold;
}

/// A connected patch of ink.
class Blob {
  Blob(this.left, this.top, this.right, this.bottom, this.area);

  /// Bounding box, edges included.
  final int left, top, right, bottom;

  /// Number of ink pixels.
  final int area;

  int get width => right - left + 1;
  int get height => bottom - top + 1;

  /// Share of the bounding box covered by ink.
  double get density => area / (width * height);

  bool contains(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;

  @override
  String toString() => 'Blob($left,$top ${width}x$height, $area)';
}

/// Ink blobs of the page (4-connectivity), ignoring specks smaller than
/// [minArea] pixels. With [paper], the patches of paper instead: the white
/// areas the ink closes off.
List<Blob> findBlobs(PageBitmap page, {int minArea = 20, bool paper = false}) {
  final w = page.width;
  final h = page.height;
  final labels = Int32List(w * h);
  final parent = <int>[0];

  int find(int x) {
    while (parent[x] != x) {
      parent[x] = parent[parent[x]];
      x = parent[x];
    }
    return x;
  }

  // First pass: provisional labels, equivalences in a union-find.
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if ((page.grey[i] >= page.threshold) != paper) continue;
      final up = y > 0 ? labels[i - w] : 0;
      final left = x > 0 ? labels[i - 1] : 0;
      if (up == 0 && left == 0) {
        labels[i] = parent.length;
        parent.add(parent.length);
      } else if (up != 0 && left != 0) {
        final a = find(up);
        final b = find(left);
        labels[i] = math.min(a, b);
        if (a != b) parent[math.max(a, b)] = math.min(a, b);
      } else {
        labels[i] = up != 0 ? up : left;
      }
    }
  }

  // Second pass: bounding boxes and areas by root label.
  final n = parent.length;
  final left = Int32List(n)..fillRange(0, n, w);
  final top = Int32List(n)..fillRange(0, n, h);
  final right = Int32List(n)..fillRange(0, n, -1);
  final bottom = Int32List(n)..fillRange(0, n, -1);
  final area = Int32List(n);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final l = labels[y * w + x];
      if (l == 0) continue;
      final r = find(l);
      area[r]++;
      if (x < left[r]) left[r] = x;
      if (x > right[r]) right[r] = x;
      if (y < top[r]) top[r] = y;
      if (y > bottom[r]) bottom[r] = y;
    }
  }
  return [
    for (var r = 1; r < n; r++)
      if (area[r] >= minArea)
        Blob(left[r], top[r], right[r], bottom[r], area[r]),
  ];
}

/// Filled boxes with light marks inside ("case pleine inversée": a white
/// number on black), with a height between [minHeight] and [maxHeight]
/// fractions of the page height and a width between [minAspect] and
/// [maxAspect] times their height.
List<Blob> findFilledBoxes(
  PageBitmap page,
  List<Blob> blobs, {
  required double minHeight,
  required double maxHeight,
  double minAspect = 0.7,
  double maxAspect = 1.45,
  int fullSides = 3,
}) {
  final minH = minHeight * page.height;
  final maxH = maxHeight * page.height;
  return [
    for (final b in blobs)
      if (b.height >= minH &&
          b.height <= maxH &&
          b.width >= b.height * minAspect &&
          b.width <= b.height * maxAspect &&
          b.density >= 0.45 &&
          b.density <= 0.96 &&
          _hasInkedEdges(page, b, fullSides))
        b,
  ];
}

/// The four sides of the box, a little inside its edges, are inked (rounded
/// corners are skipped): [fullSides] of them fully, the others partly.
bool _hasInkedEdges(PageBitmap page, Blob b, int fullSides) {
  // A wide number ("10") can nearly cut one side: three full sides and a
  // little ink on the fourth are enough for a step box. A small code box,
  // whose digits come close to its sides, needs two.
  final sides = edgeInk(page, b)..sort();
  final weak = fullSides >= 3 ? 0.2 : 0.4;
  return sides[0] >= weak && sides[4 - fullSides] >= 0.85;
}

/// Share of ink in the rectangle [left], [top], [width], [height] (pixels,
/// clipped to the page).
double inkShare(PageBitmap page, int left, int top, int width, int height) {
  var ink = 0, all = 0;
  for (var y = math.max(0, top); y < math.min(page.height, top + height); y++) {
    for (
      var x = math.max(0, left);
      x < math.min(page.width, left + width);
      x++
    ) {
      all++;
      if (page.isInk(x, y)) ink++;
    }
  }
  return all == 0 ? 0 : ink / all;
}

/// Ink share of the four sides of [b] (top, bottom, left, right), each the
/// best of the three lines nearest that side, over its middle half.
List<double> edgeInk(PageBitmap page, Blob b) {
  double row(int y) {
    var ink = 0, all = 0;
    for (var x = b.left + b.width ~/ 4; x <= b.right - b.width ~/ 4; x++) {
      all++;
      if (page.isInk(x, y)) ink++;
    }
    return all == 0 ? 0 : ink / all;
  }

  double column(int x) {
    var ink = 0, all = 0;
    for (var y = b.top + b.height ~/ 4; y <= b.bottom - b.height ~/ 4; y++) {
      all++;
      if (page.isInk(x, y)) ink++;
    }
    return all == 0 ? 0 : ink / all;
  }

  // Wide numbers ("13") come close to the edges: the best of three lines
  // near each side counts.
  double best(double Function(int) line, int from, int step) =>
      [for (var k = 0; k < 3; k++) line(from + step * k)].reduce(math.max);
  return [
    best(row, b.top + 1, 1),
    best(row, b.bottom - 1, -1),
    best(column, b.left + 1, 1),
    best(column, b.right - 1, -1),
  ];
}

/// Thin rectangular outlines large enough to frame a step: at least
/// [minWidth] of the page width and [minHeight] of its height, with little
/// ink inside.
List<Blob> findFrames(
  PageBitmap page,
  List<Blob> blobs, {
  double minWidth = 0.25,
  double minHeight = 0.08,
}) {
  return [
    for (final b in blobs)
      if (b.width >= minWidth * page.width &&
          b.height >= minHeight * page.height &&
          b.density < 0.2)
        b,
  ];
}
