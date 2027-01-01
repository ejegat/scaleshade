/// Distance between two colours as the eye perceives it (CIE76 delta E in
/// the Lab colour space): about 2 is barely visible, above 10 is clearly a
/// different colour.
///
/// Used to suggest paints of a similar shade. Catalogue colours are only
/// approximate previews, so the result is a hint, never a match.
library;

import 'dart:math';

/// Delta E between two ARGB colours (0xFFRRGGBB); alpha is ignored.
double colorDistance(int a, int b) {
  final (l1, a1, b1) = _lab(a);
  final (l2, a2, b2) = _lab(b);
  return sqrt(pow(l1 - l2, 2) + pow(a1 - a2, 2) + pow(b1 - b2, 2));
}

/// How light an ARGB colour looks, from 0 (black) to 100 (white).
double lightness(int argb) => _lab(argb).$1;

/// sRGB → linear RGB → XYZ (D65) → Lab.
(double, double, double) _lab(int argb) {
  double linear(int channel) {
    final c = channel / 255;
    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  final r = linear((argb >> 16) & 0xFF);
  final g = linear((argb >> 8) & 0xFF);
  final b = linear(argb & 0xFF);

  // Reference white D65.
  final x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047;
  final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
  final z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;

  double f(double t) =>
      t > 0.008856 ? pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;

  final fx = f(x);
  final fy = f(y);
  final fz = f(z);
  return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}
