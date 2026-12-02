/// Image processing of manual pages, run in a background isolate so the
/// screen stays fluid.
library;

import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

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

PageImage _encode(img.Image image) => (
  bytes: img.encodeJpg(image, quality: 88),
  width: image.width,
  height: image.height,
);
