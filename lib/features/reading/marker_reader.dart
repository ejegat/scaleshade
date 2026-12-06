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

/// Conventions of a manual's step numbers: white numbers in black boxes
/// (Platz / NuNu), or outlined numbers in the corner of each step's frame
/// (Revell). Brick 7d makes profiles editable.
class StepMarkerProfile {
  const StepMarkerProfile({
    required this.name,
    required this.minHeight,
    required this.maxHeight,
    this.framed = false,
  });

  final String name;

  /// Steps drawn in frames, numbered with outlined digits (Revell).
  final bool framed;

  /// Height of a step box, as fractions of the page height.
  final double minHeight;
  final double maxHeight;

  static const platz = StepMarkerProfile(
    name: 'Platz / NuNu',
    minHeight: 0.015,
    maxHeight: 0.026,
  );

  static const revell = StepMarkerProfile(
    name: 'Revell',
    minHeight: 0.016,
    maxHeight: 0.05,
    framed: true,
  );

  /// The profile of a kit maker: Revell's framed steps, otherwise the
  /// black boxes of Platz / NuNu.
  static StepMarkerProfile forManufacturer(String manufacturer) =>
      manufacturer.trim().toLowerCase().contains('revell') ? revell : platz;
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
  final sheet = contactSheet(page, boxes);
  return PageScan(
    width: page.width,
    height: page.height,
    boxes: boxes,
    frames: frames,
    sheet: sheet.png,
    cells: sheet.cells,
    shapes: sheet.shapes,
  );
}

/// Copies of boxes holding white marks on black, laid out for the text
/// reader: [png] is the image, [cells] where each box sits on it, [shapes]
/// the number guessed from each mark's shape (see [PageScan.shapes]).
typedef ContactSheet = ({Uint8List png, List<Rect> cells, List<int?> shapes});

/// Builds the contact sheet of [boxes] (at least one): each box is
/// inverted (black digits on white), enlarged to the same digit height and
/// put in its own cell, so the text reader reads them all in one pass.
ContactSheet contactSheet(PageBitmap page, List<Blob> boxes) {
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
    // A small box's digits may touch its sides (a narrow "215"): only one
    // pixel is left out there.
    // (A step box, 36 px or more, keeps the plain copy read in brick 7a.)
    final small = scale >= 3;
    final sideRim = small ? 1 : rim;
    bool inside(int sx, int sy) =>
        sx - b.left >= sideRim &&
        b.right - sx >= sideRim &&
        sy - b.top >= rim &&
        b.bottom - sy >= rim;
    // A small box (a colour code, some 24 px high) is enlarged three times or more: it is
    // sampled smoothly, cut at its own mid-grey and its strokes thickened,
    // or the text reader sees thin staircase digits.
    final cut = small ? _midGrey(page, b, rim) : page.threshold;
    final digits = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final fy = b.top + (y + 0.5) / scale - 0.5;
      final sy = b.top + (y / scale).floor();
      for (var x = 0; x < w; x++) {
        final fx = b.left + (x + 0.5) / scale - 0.5;
        final sx = b.left + (x / scale).floor();
        // Inverted: white digits become black on white, the black box
        // becomes the white background.
        final light = small
            ? _greyAt(page, fx, fy) >= cut
            : !page.isInk(sx, sy);
        if (inside(sx, sy) && light) digits[y * w + x] = 1;
      }
    }
    const bold = 0;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var on = digits[y * w + x] == 1;
        for (var dy = -bold; !on && dy <= bold; dy++) {
          for (var dx = -bold; !on && dx <= bold; dx++) {
            final nx = x + dx, ny = y + dy;
            on =
                nx >= 0 &&
                ny >= 0 &&
                nx < w &&
                ny < h &&
                dx * dx + dy * dy <= bold * bold &&
                digits[ny * w + nx] == 1;
          }
        }
        sheet.setPixelR(ox + x, oy + y, on ? 0 : 255);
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
  return (png: img.encodePng(sheet), cells: cells, shapes: shapes);
}

/// Grey level of the page at a point between pixels (bilinear).
double _greyAt(PageBitmap page, double x, double y) {
  final x0 = x.floor().clamp(0, page.width - 1);
  final y0 = y.floor().clamp(0, page.height - 1);
  final x1 = math.min(x0 + 1, page.width - 1);
  final y1 = math.min(y0 + 1, page.height - 1);
  final ax = (x - x0).clamp(0.0, 1.0), ay = (y - y0).clamp(0.0, 1.0);
  double g(int px, int py) => page.grey[py * page.width + px].toDouble();
  final top = g(x0, y0) * (1 - ax) + g(x1, y0) * ax;
  final bottom = g(x0, y1) * (1 - ax) + g(x1, y1) * ax;
  return top * (1 - ay) + bottom * ay;
}

/// Halfway between the darkest and lightest grey inside a box: where its
/// white digits part from its black ground.
int _midGrey(PageBitmap page, Blob b, int rim) {
  var low = 255, high = 0;
  for (var y = b.top + rim; y <= b.bottom - rim; y++) {
    for (var x = b.left + rim; x <= b.right - rim; x++) {
      final g = page.grey[y * page.width + x];
      if (g < low) low = g;
      if (g > high) high = g;
    }
  }
  return high - low < 40 ? page.threshold : low + (high - low) * 3 ~/ 5;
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

/// The text read in each cell of a contact sheet ('' when none).
List<String> cellTexts(List<Rect> cells, List<ReadWord> words) {
  final texts = List<String>.filled(cells.length, '');
  for (final word in words) {
    final centre = word.box.center;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i].contains(centre)) texts[i] = '${texts[i]}${word.text}';
    }
  }
  return texts;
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
int? parseStepNumber(String text) => parseNumber(text, maxDigits: 2);

/// A number of 1 to [maxDigits] digits from read text, with the usual
/// confusions of letters for digits fixed; null when it is not one (or 0).
int? parseNumber(String text, {required int maxDigits}) {
  final cleaned = text
      .trim()
      .replaceAll(RegExp('[OoDQ]'), '0')
      .replaceAll(RegExp(r'[Il|!iLj\[\]]'), '1')
      .replaceAll(RegExp('[Ss]'), '5')
      .replaceAll(RegExp('[Zz]'), '2')
      .replaceAll('B', '8')
      .replaceAll(RegExp(r'[\s.,]'), '');
  if (!RegExp('^[0-9]{1,$maxDigits}\$').hasMatch(cleaned)) return null;
  final n = int.parse(cleaned);
  return n == 0 ? null : n;
}

/// The step numbers of a scanned page: the words read on its contact sheet,
/// matched to the cells they fall in.
List<StepMark> marksOf(PageScan scan, List<ReadWord> words, int pageIndex) {
  final texts = cellTexts(scan.cells, words);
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
