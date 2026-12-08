import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/features/placements/label_box.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';

void main() {
  // A page 1700 px wide, as stored: "C12" in bold characters 14 x 24 px,
  // a colour mark (black box with a white number) glued to its right, a
  // long line of the drawing below.
  final image = img.Image(width: 1700, height: 1200);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  final black = img.ColorRgb8(0, 0, 0);
  final white = img.ColorRgb8(255, 255, 255);
  void rect(int x, int y, int w, int h, img.Color c) =>
      img.fillRect(image, x1: x, y1: y, x2: x + w - 1, y2: y + h - 1, color: c);
  // "C": a box open on the right.
  rect(500, 600, 16, 24, black);
  rect(506, 606, 10, 12, white);
  // "1" and "2": solid strokes, taller than wide.
  rect(520, 600, 8, 24, black);
  rect(532, 600, 14, 24, black);
  rect(536, 604, 10, 6, white);
  // The colour mark, 4 px after the "2".
  rect(550, 598, 30, 28, black);
  rect(556, 604, 18, 16, white);
  // A line of the drawing.
  rect(300, 700, 600, 3, black);
  final page = PageBitmap.fromImage(image);

  ({int left, int top, int right, int bottom}) pixels(LabelBox b) => (
    left: (b.left * 1700).round(),
    top: (b.top * 1200).round(),
    right: ((b.left + b.width) * 1700).round(),
    bottom: ((b.top + b.height) * 1200).round(),
  );

  test('boxes the reference touched, not the colour mark next to it', () {
    final box = findLabelBox(page, 524 / 1700, 612 / 1200)!;
    final p = pixels(box);
    expect(p.left, inInclusiveRange(494, 500));
    expect(p.right, inInclusiveRange(546, 550));
    expect(p.top, inInclusiveRange(594, 600));
    expect(p.bottom, inInclusiveRange(624, 630));
  });

  test('a touch just beside the reference still finds it', () {
    expect(findLabelBox(page, 490 / 1700, 612 / 1200), isNotNull);
  });

  test('nothing on a colour mark, on a line or on paper', () {
    expect(findLabelBox(page, 565 / 1700, 600 / 1200), isNull);
    expect(findLabelBox(page, 800 / 1700, 701 / 1200), isNull);
    expect(findLabelBox(page, 1200 / 1700, 300 / 1200), isNull);
  });
}
