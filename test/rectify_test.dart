import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/features/manual/page_images.dart';

/// A white sheet lying askew on a dark table (a parallelogram, so the
/// expected positions are exact), with a black square printed in its
/// middle.
img.Image _photo() {
  const w = 800, h = 600;
  final image = img.Image(width: w, height: h)
    ..clear(img.ColorRgb8(60, 50, 40));
  final sheet = [
    (x: 220.0, y: 60.0),
    (x: 620.0, y: 120.0),
    (x: 560.0, y: 560.0),
    (x: 160.0, y: 500.0),
  ];
  img.fillPolygon(
    image,
    vertices: [for (final p in sheet) img.Point(p.x, p.y)],
    color: img.ColorRgb8(245, 245, 240),
  );
  // Square in the middle of the sheet, drawn through the same perspective:
  // its corners are the sheet's points at 40 % and 60 %.
  ({double x, double y}) lerp(double u, double v) {
    final top = (
      x: sheet[0].x + (sheet[1].x - sheet[0].x) * u,
      y: sheet[0].y + (sheet[1].y - sheet[0].y) * u,
    );
    final bottom = (
      x: sheet[3].x + (sheet[2].x - sheet[3].x) * u,
      y: sheet[3].y + (sheet[2].y - sheet[3].y) * u,
    );
    return (
      x: top.x + (bottom.x - top.x) * v,
      y: top.y + (bottom.y - top.y) * v,
    );
  }

  img.fillPolygon(
    image,
    vertices: [
      for (final (u, v) in [(0.4, 0.4), (0.6, 0.4), (0.6, 0.6), (0.4, 0.6)])
        img.Point(lerp(u, v).x, lerp(u, v).y),
    ],
    color: img.ColorRgb8(0, 0, 0),
  );
  return image;
}

void main() {
  test('finds the corners of a sheet photographed at an angle', () {
    final corners = sheetCorners(_photo())!;
    const expected = [
      (220 / 799, 60 / 599),
      (620 / 799, 120 / 599),
      (560 / 799, 560 / 599),
      (160 / 799, 500 / 599),
    ];
    for (var k = 0; k < 4; k++) {
      expect(corners[k].x, closeTo(expected[k].$1, 0.015));
      expect(corners[k].y, closeTo(expected[k].$2, 0.015));
    }
  });

  test('a page that fills the image has no sheet to find', () {
    final scan = img.Image(width: 400, height: 560)
      ..clear(img.ColorRgb8(250, 250, 250));
    img.fillRect(
      scan,
      x1: 50,
      y1: 50,
      x2: 350,
      y2: 200,
      color: img.ColorRgb8(0, 0, 0),
    );
    expect(sheetCorners(scan), isNull);
  });

  test('straightening puts the printed square back in the middle', () {
    final photo = _photo();
    final flat = rectify(photo, sheetCorners(photo)!);
    // Dark pixels of the result: their bounding box is the square.
    var left = flat.width, right = 0, top = flat.height, bottom = 0;
    for (final p in flat) {
      if (p.r < 100) {
        if (p.x < left) left = p.x;
        if (p.x > right) right = p.x;
        if (p.y < top) top = p.y;
        if (p.y > bottom) bottom = p.y;
      }
    }
    expect(left / flat.width, closeTo(0.4, 0.03));
    expect(right / flat.width, closeTo(0.6, 0.03));
    expect(top / flat.height, closeTo(0.4, 0.03));
    expect(bottom / flat.height, closeTo(0.6, 0.03));
  });
}
