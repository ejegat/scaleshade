/// Image processing of manual pages, run in a background isolate so the
/// screen stays fluid.
library;

import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../reading/page_analysis.dart' show otsuThreshold;

/// Longest side of a stored manual page: enough to read small print.
const maxPageSide = 2400;

/// A processed page image, ready to store.
typedef PageImage = ({Uint8List bytes, int width, int height});

/// Applies the photo's EXIF orientation, shrinks it to [maxPageSide] and
/// re-encodes it as JPEG.
Future<PageImage> normalizePage(Uint8List bytes) {
  return Isolate.run(() {
    var image = img.decodeImage(bytes);
    if (image == null) throw const FormatException('Image illisible');
    image = img.bakeOrientation(image);
    final longest = max(image.width, image.height);
    if (longest > maxPageSide) {
      image = image.width >= image.height
          ? img.copyResize(image, width: maxPageSide)
          : img.copyResize(image, height: maxPageSide);
    }
    return _encode(image);
  });
}

/// Rotates the page by [quarterTurns] clockwise, then keeps the part given
/// as fractions of the rotated image (left, top, width, height: 0 to 1).
Future<PageImage> cropPage(
  Uint8List bytes, {
  required int quarterTurns,
  required double left,
  required double top,
  required double width,
  required double height,
}) {
  return Isolate.run(() {
    var image = img.decodeImage(bytes);
    if (image == null) throw const FormatException('Image illisible');
    image = img.bakeOrientation(image);
    final turns = quarterTurns % 4;
    if (turns != 0) image = img.copyRotate(image, angle: 90 * turns);
    final x = (left * image.width).round().clamp(0, image.width - 1);
    final y = (top * image.height).round().clamp(0, image.height - 1);
    image = img.copyCrop(
      image,
      x: x,
      y: y,
      width: (width * image.width).round().clamp(1, image.width - x),
      height: (height * image.height).round().clamp(1, image.height - y),
    );
    return _encode(image);
  });
}

/// A point as fractions of a page (0 to 1).
typedef FracPoint = ({double x, double y});

/// Corners of the sheet of paper on a photo taken at an angle, as fractions
/// of the image rotated by [quarterTurns]: top left, top right, bottom
/// right, bottom left. Null when no sheet stands out from the background
/// (a scan, a PDF page, or a photo already cropped to the sheet).
Future<List<FracPoint>?> findSheetCorners(
  Uint8List bytes, {
  int quarterTurns = 0,
}) {
  return Isolate.run(() {
    var image = img.decodeImage(bytes);
    if (image == null) throw const FormatException('Image illisible');
    image = _turned(img.bakeOrientation(image), quarterTurns);
    return sheetCorners(image);
  });
}

/// [findSheetCorners] on a decoded image (synchronous, for tests).
List<FracPoint>? sheetCorners(img.Image image) {
  // A small copy is enough to find the edges of the sheet.
  const side = 480;
  final small = image.width >= image.height
      ? img.copyResize(image, width: min(side, image.width))
      : img.copyResize(image, height: min(side, image.height));
  final w = small.width, h = small.height;
  final grey = Uint8List(w * h);
  var i = 0;
  for (final p in small) {
    grey[i++] = img.getLuminanceRgb(p.r, p.g, p.b).round().clamp(0, 255);
  }
  final threshold = otsuThreshold(grey);

  // Largest patch of paper (light pixels, 4-connected).
  final label = Int32List(w * h);
  var bestLabel = 0, bestSize = 0, next = 0;
  final queue = Int32List(w * h);
  for (var start = 0; start < w * h; start++) {
    if (label[start] != 0 || grey[start] < threshold) continue;
    next++;
    var head = 0, tail = 0;
    queue[tail++] = start;
    label[start] = next;
    while (head < tail) {
      final p = queue[head++];
      final x = p % w, y = p ~/ w;
      for (final q in [
        if (x > 0) p - 1,
        if (x < w - 1) p + 1,
        if (y > 0) p - w,
        if (y < h - 1) p + w,
      ]) {
        if (label[q] == 0 && grey[q] >= threshold) {
          label[q] = next;
          queue[tail++] = q;
        }
      }
    }
    if (tail > bestSize) {
      bestSize = tail;
      bestLabel = next;
    }
  }
  if (bestSize < w * h * 0.2) return null;

  // Its corners: the points furthest along each diagonal.
  var tl = 0, tr = 0, br = 0, bl = 0;
  double tlV = double.infinity, brV = -double.infinity;
  double trV = -double.infinity, blV = double.infinity;
  for (var p = 0; p < w * h; p++) {
    if (label[p] != bestLabel) continue;
    final x = p % w, y = p ~/ w;
    final sum = (x + y).toDouble(), diff = (x - y).toDouble();
    if (sum < tlV) (tlV, tl) = (sum, p);
    if (sum > brV) (brV, br) = (sum, p);
    if (diff > trV) (trV, tr) = (diff, p);
    if (diff < blV) (blV, bl) = (diff, p);
  }
  FracPoint at(int p) => (x: (p % w) / (w - 1), y: (p ~/ w) / (h - 1));
  final corners = [at(tl), at(tr), at(br), at(bl)];
  // Corners on the image's own corners: the sheet fills the photo already.
  const frame = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)];
  var flat = true;
  for (var k = 0; k < 4; k++) {
    if ((corners[k].x - frame[k].$1).abs() > 0.02 ||
        (corners[k].y - frame[k].$2).abs() > 0.02) {
      flat = false;
    }
  }
  return flat ? null : corners;
}

/// Rotates the page by [quarterTurns], then maps the sheet whose [corners]
/// are given (top left, top right, bottom right, bottom left, as fractions
/// of the rotated image) onto a flat rectangle: a photo taken at an angle
/// comes out straight.
Future<PageImage> rectifyPage(
  Uint8List bytes, {
  required int quarterTurns,
  required List<FracPoint> corners,
}) {
  return Isolate.run(() {
    var image = img.decodeImage(bytes);
    if (image == null) throw const FormatException('Image illisible');
    image = _turned(img.bakeOrientation(image), quarterTurns);
    return _encode(rectify(image, corners));
  });
}

/// [rectifyPage] on a decoded image (synchronous, for tests).
img.Image rectify(img.Image image, List<FracPoint> corners) {
  final pts = [
    for (final c in corners)
      (x: c.x * (image.width - 1), y: c.y * (image.height - 1)),
  ];
  double dist(int a, int b) =>
      sqrt(pow(pts[a].x - pts[b].x, 2) + pow(pts[a].y - pts[b].y, 2));
  var outW = max(dist(0, 1), dist(3, 2)).round();
  var outH = max(dist(0, 3), dist(1, 2)).round();
  final scale = min(1.0, maxPageSide / max(outW, outH));
  outW = max(2, (outW * scale).round());
  outH = max(2, (outH * scale).round());

  // Homography from the output rectangle to the photo.
  final m = _homography([
    (x: 0.0, y: 0.0),
    (x: outW - 1.0, y: 0.0),
    (x: outW - 1.0, y: outH - 1.0),
    (x: 0.0, y: outH - 1.0),
  ], pts);
  final out = img.Image(width: outW, height: outH);
  for (var y = 0; y < outH; y++) {
    for (var x = 0; x < outW; x++) {
      final d = m[6] * x + m[7] * y + 1;
      final sx = (m[0] * x + m[1] * y + m[2]) / d;
      final sy = (m[3] * x + m[4] * y + m[5]) / d;
      out.setPixel(
        x,
        y,
        image.getPixelInterpolate(
          sx.clamp(0, image.width - 1.0),
          sy.clamp(0, image.height - 1.0),
          interpolation: img.Interpolation.linear,
        ),
      );
    }
  }
  return out;
}

/// The 8 coefficients of the projective map sending each point of [from]
/// to the point of [to] with the same index (4 points each).
List<double> _homography(
  List<({double x, double y})> from,
  List<({double x, double y})> to,
) {
  // a·x + b·y + c − g·x·X − h·y·X = X, and the same for Y.
  final rows = <List<double>>[];
  for (var k = 0; k < 4; k++) {
    final (x, y) = (from[k].x, from[k].y);
    final (tx, ty) = (to[k].x, to[k].y);
    rows.add([x, y, 1, 0, 0, 0, -x * tx, -y * tx, tx]);
    rows.add([0, 0, 0, x, y, 1, -x * ty, -y * ty, ty]);
  }
  // Gaussian elimination with partial pivoting.
  for (var col = 0; col < 8; col++) {
    var pivot = col;
    for (var r = col + 1; r < 8; r++) {
      if (rows[r][col].abs() > rows[pivot][col].abs()) pivot = r;
    }
    final tmp = rows[col];
    rows[col] = rows[pivot];
    rows[pivot] = tmp;
    final p = rows[col][col];
    if (p.abs() < 1e-12) throw const FormatException('Coins alignés');
    for (var r = 0; r < 8; r++) {
      if (r == col) continue;
      final f = rows[r][col] / p;
      for (var c = col; c < 9; c++) {
        rows[r][c] -= f * rows[col][c];
      }
    }
  }
  return [for (var r = 0; r < 8; r++) rows[r][8] / rows[r][r]];
}

img.Image _turned(img.Image image, int quarterTurns) {
  final turns = quarterTurns % 4;
  return turns == 0 ? image : img.copyRotate(image, angle: 90 * turns);
}

PageImage _encode(img.Image image) => (
  bytes: img.encodeJpg(image, quality: 88),
  width: image.width,
  height: image.height,
);
