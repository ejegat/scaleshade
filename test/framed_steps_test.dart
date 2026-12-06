import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/features/reading/framed_steps.dart';
import 'package:scaleshade/features/reading/marker_reader.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';
import 'package:scaleshade/features/reading/step_detection.dart';

final _black = img.ColorRgb8(0, 0, 0);

img.Image _page() =>
    img.Image(width: 1700, height: 2400)..clear(img.ColorRgb8(255, 255, 255));

void _rect(img.Image page, int x1, int y1, int x2, int y2, {int t = 3}) =>
    img.drawRect(
      page,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      color: _black,
      thickness: t,
    );

/// An outlined "1": a tall contour, white inside.
void _outlinedDigit(img.Image page, int x, int y) =>
    _rect(page, x, y, x + 24, y + 60);

FracRect _frac(double l, double t, double w, double h) =>
    (left: l, top: t, width: w, height: h);

void main() {
  group('outlined numbers', () {
    test('a contour is filled, the hole inside it is not', () {
      // An outlined "0": an outer contour and, inside, the hole's contour.
      final image = _page();
      _rect(image, 100, 100, 160, 200);
      _rect(image, 120, 130, 140, 170);
      final page = PageBitmap.fromImage(image);
      final filled = fillOutlines(
        page,
        const Rect.fromLTRB(100, 100, 161, 201),
      );
      bool inkAt(int x, int y) =>
          filled.ink[(y - filled.top) * filled.width + (x - filled.left)] == 1;
      expect(inkAt(110, 150), isTrue, reason: 'inside the stroke');
      expect(inkAt(101, 101), isTrue, reason: 'the contour');
      expect(inkAt(130, 150), isFalse, reason: 'the hole');
      expect(inkAt(98, 98), isFalse, reason: 'the paper around');
    });
  });

  group('step frames', () {
    test('cells of the grid with a number in their corner are steps', () {
      final image = _page();
      // Page border, a line across, a line down the top half: three cells.
      _rect(image, 100, 100, 1600, 2300, t: 5);
      img.drawLine(
        image,
        x1: 100,
        y1: 1000,
        x2: 1600,
        y2: 1000,
        color: _black,
        thickness: 5,
      );
      img.drawLine(
        image,
        x1: 850,
        y1: 100,
        x2: 850,
        y2: 1000,
        color: _black,
        thickness: 5,
      );
      _outlinedDigit(image, 120, 125);
      _outlinedDigit(image, 870, 125);
      _outlinedDigit(image, 120, 1025);
      // A detail box inside the last step, with a mark in its corner: not
      // a step.
      _rect(image, 900, 1400, 1300, 1700, t: 4);
      _outlinedDigit(image, 915, 1415);

      final scan = scanFramedPage(img.encodePng(image));
      expect(scan.steps, hasLength(3));
      expect(
        [for (final s in scan.steps) s.number.left.round()],
        [120, 870, 120],
      );
      // The last step reaches the bottom of the page border.
      expect(scan.steps.last.frame.bottom, greaterThan(2290));
      expect(scan.sheet, isNotNull);
      expect(scan.cells, hasLength(3));
    });

    test('a page without frames has no step', () {
      final image = _page();
      _outlinedDigit(image, 120, 125);
      expect(scanFramedPage(img.encodePng(image)).steps, isEmpty);
    });
  });

  group('framed steps plan', () {
    ({FracRect frame, FracRect box, int? number}) frame(int? n, double top) => (
      frame: _frac(0.05, top, 0.9, 0.2),
      box: _frac(0.06, top + 0.01, 0.03, 0.03),
      number: n,
    );

    test('numbers not read are counted on; a repeat is left aside', () {
      final plan = planFramedSteps([
        (pageIndex: 5, frames: [frame(1, 0.05), frame(null, 0.3)]),
        (
          pageIndex: 6,
          frames: [frame(3, 0.05), frame(null, 0.3), frame(5, 0.55)],
        ),
        // A decal view numbered like a step already seen.
        (pageIndex: 7, frames: [frame(5, 0.05)]),
      ]);
      expect([for (final s in plan.steps) s.number], [1, 2, 3, 4, 5]);
      expect(plan.steps[1].zones.keys.single, 5);
      expect(plan.ignored.single.pageIndex, 7);
      expect(plan.missing, isEmpty);
    });

    test('a misread number takes the place its frame has in the page', () {
      // Step 1 read "11": put back first, before 2.
      final plan = planFramedSteps([
        (pageIndex: 0, frames: [frame(11, 0.05), frame(2, 0.3)]),
        (pageIndex: 1, frames: [frame(3, 0.05), frame(4, 0.3)]),
      ]);
      expect([for (final s in plan.steps) s.number], [1, 2, 3, 4]);
      expect(plan.steps.first.zones[0]!.top, 0.05);
      expect(plan.ignored, isEmpty);
    });

    test('steps one above the other come in the order of their numbers', () {
      // Reading order gives 1, 3, 2 (two steps stacked on the left, one
      // tall on the right).
      final plan = planFramedSteps([
        (pageIndex: 0, frames: [frame(1, 0.05), frame(3, 0.06), frame(2, 0.4)]),
      ]);
      expect([for (final s in plan.steps) s.number], [1, 2, 3]);
      expect(plan.ignored, isEmpty);
    });
  });

  test('Revell kits get the framed steps profile', () {
    expect(StepMarkerProfile.forManufacturer('Revell').framed, isTrue);
    expect(StepMarkerProfile.forManufacturer('Platz').framed, isFalse);
  });
}
