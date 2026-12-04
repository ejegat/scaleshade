/// Reading the numbers printed white on black in step boxes (brick 7a).
///
/// The candidate boxes of a page are copied, inverted (black digits on
/// white) and enlarged onto one "contact sheet", read by the text
/// recognizer in a single pass. Building the sheet is pure Dart; reading it
/// goes through a [TextReader], ML Kit on Android.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

import 'page_analysis.dart';
import 'step_detection.dart';

/// Conventions of a manual's step numbers. Only the Platz / NuNu profile
/// exists in brick 7a; brick 7d makes profiles editable.
class StepMarkerProfile {
  const StepMarkerProfile({
    required this.name,
    required this.minHeight,
    required this.maxHeight,
  });

  final String name;

  /// Height of a step box, as fractions of the page height.
  final double minHeight;
  final double maxHeight;

  static const platz = StepMarkerProfile(
    name: 'Platz / NuNu',
    minHeight: 0.015,
    maxHeight: 0.026,
  );
}

/// What the image analysis found on a page, ready to be read.
class PageScan {
  const PageScan({
    required this.width,
    required this.height,
    required this.boxes,
    required this.frames,
    required this.sheet,
    required this.cells,
    this.shapes = const [],
  });

  /// Page size in pixels.
  final int width;
  final int height;

  /// Candidate step boxes, in pixels.
  final List<Blob> boxes;

  /// Frames drawn on the page, in pixels.
  final List<Blob> frames;

  /// Contact sheet (PNG) of the candidate boxes; null when there is none.
  final Uint8List? sheet;

  /// Where each box sits on the sheet, in the same order as [boxes].
  final List<Rect> cells;

  /// Number guessed from the shape of each box's mark, when the text reader
  /// reads nothing (a lone "1" is often skipped), same order as [boxes].
  final List<int?> shapes;

  FracRect fraction(Blob b) => (
    left: b.left / width,
    top: b.top / height,
    width: b.width / width,
    height: b.height / height,
  );
}

/// Size of a cell of the contact sheet and of the digits in it, in pixels.
const _cellWidth = 260;
const _cellHeight = 160;
const _digitHeight = 96;
const _columns = 6;

/// Finds the candidate step boxes and frames of a page image and builds the
/// contact sheet. Heavy: run it in a background isolate.
PageScan scanPage(Uint8List bytes, StepMarkerProfile profile) {
  final page = PageBitmap.decode(bytes);
  final blobs = findBlobs(page);
  final boxes = findFilledBoxes(
    page,
    blobs,
    minHeight: profile.minHeight,
    maxHeight: profile.maxHeight,
  );
  final frames = findFrames(page, blobs);
  if (boxes.isEmpty) {
    return PageScan(
      width: page.width,
      height: page.height,
      boxes: const [],
      frames: frames,
      sheet: null,
      cells: const [],
    );
  }
  final rows = (boxes.length + _columns - 1) ~/ _columns;
  final sheet = img.Image(
    width: _cellWidth * math.min(_columns, boxes.length),
    height: _cellHeight * rows,
    numChannels: 1,
  )..clear(img.ColorRgb8(255, 255, 255));
  final cells = <Rect>[];
  final shapes = <int?>[];
  for (var i = 0; i < boxes.length; i++) {
    final b = boxes[i];
    final x0 = (i % _columns) * _cellWidth;
    final y0 = (i ~/ _columns) * _cellHeight;
    final scale = _digitHeight / b.height;
    final w = (b.width * scale).round();
    final h = (b.height * scale).round();
    final ox = x0 + (_cellWidth - w) ~/ 2;
    final oy = y0 + (_cellHeight - h) ~/ 2;
    // A thin rim of the box is left out: its grey edge would otherwise
    // stick to the digits as a stroke ("1|").
    final rim = math.max(2, (b.height * 0.07).round());
    // Inverted and thresholded: white digits become black on white, the
    // black box becomes the white background.
    for (var y = 0; y < h; y++) {
      final sy = b.top + (y / scale).floor();
      for (var x = 0; x < w; x++) {
        final sx = b.left + (x / scale).floor();
        final inside =
            sx - b.left >= rim &&
            b.right - sx >= rim &&
            sy - b.top >= rim &&
            b.bottom - sy >= rim;
        final digit = inside && !page.isInk(sx, sy);
        sheet.setPixelR(ox + x, oy + y, digit ? 0 : 255);
      }
    }
    shapes.add(_shapeOf(sheet, ox, oy, w, h));
    cells.add(
      Rect.fromLTWH(
        x0.toDouble(),
        y0.toDouble(),
        _cellWidth * 1.0,
        _cellHeight * 1.0,
      ),
    );
  }
  return PageScan(
    width: page.width,
    height: page.height,
    boxes: boxes,
    frames: frames,
    sheet: img.encodePng(sheet),
    cells: cells,
    shapes: shapes,
  );
}

/// 1 when the copy of a box holds a single tall, narrow stroke (how a "1"
/// looks), null otherwise.
int? _shapeOf(img.Image sheet, int ox, int oy, int w, int h) {
  final grey = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      grey[y * w + x] = sheet.getPixel(ox + x, oy + y).r.toInt();
    }
  }
  final cell = PageBitmap(w, h, grey);
  final marks = findBlobs(cell, minArea: 40);
  if (marks.length != 1) return null;
  final m = marks.single;
  return m.height >= h * 0.5 && m.width <= m.height * 0.45 ? 1 : null;
}

/// A word found by the text reader, with its box on the image read.
typedef ReadWord = ({String text, Rect box});

/// Reads the words of an image file.
abstract interface class TextReader {
  Future<List<ReadWord>> read(String imagePath);
  Future<void> close();
}

/// ML Kit, Latin script, model bundled with the app (no download, works
/// offline). Android only.
class MlKitTextReader implements TextReader {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Automatic reading needs ML Kit, which exists on Android (and iOS) only.
  static bool get isAvailable => Platform.isAndroid;

  @override
  Future<List<ReadWord>> read(String imagePath) async {
    final result = await _recognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    return [
      for (final block in result.blocks)
        for (final line in block.lines)
          for (final element in line.elements)
            (text: element.text, box: element.boundingBox),
    ];
  }

  @override
  Future<void> close() => _recognizer.close();
}

/// A step number from read text: one or two digits, with the usual
/// confusions of letters for digits fixed. Null when it is not a number.
int? parseStepNumber(String text) {
  final cleaned = text
      .trim()
      .replaceAll(RegExp('[OoDQ]'), '0')
      .replaceAll(RegExp('[Il|!iLj]'), '1')
      .replaceAll(RegExp('[Ss]'), '5')
      .replaceAll(RegExp('[Zz]'), '2')
      .replaceAll('B', '8')
      .replaceAll(RegExp(r'[\s.,]'), '');
  if (!RegExp(r'^\d{1,2}$').hasMatch(cleaned)) return null;
  final n = int.parse(cleaned);
  return n == 0 ? null : n;
}

/// The step numbers of a scanned page: the words read on its contact sheet,
/// matched to the cells they fall in.
List<StepMark> marksOf(PageScan scan, List<ReadWord> words, int pageIndex) {
  final texts = List<String>.filled(scan.cells.length, '');
  for (final word in words) {
    final centre = word.box.center;
    for (var i = 0; i < scan.cells.length; i++) {
      if (scan.cells[i].contains(centre)) {
        texts[i] = '${texts[i]}${word.text}';
      }
    }
  }
  return [
    for (var i = 0; i < scan.cells.length; i++)
      if (parseStepNumber(texts[i]) ??
              (texts[i].trim().isEmpty && i < scan.shapes.length
                  ? scan.shapes[i]
                  : null)
          case final n?)
        StepMark(
          pageIndex: pageIndex,
          number: n,
          box: scan.fraction(scan.boxes[i]),
        ),
  ];
}
