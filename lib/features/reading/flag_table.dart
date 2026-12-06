/// Reading a colour table of letters in flags (Revell, brick 7b).
///
/// Revell names the colours of a manual by letters (A, B, C…), each printed
/// in a "flag": a box outline whose right side is cut in a notch (`[A<`).
/// The table puts the flags in a grid; under each, the colour's name in
/// many languages, the Revell code at the end of the first line
/// ("aluminium, metallic 99"). A mix shows "50% + 50%" in big type, then
/// one line per paint with its code.
///
/// The flags are found by image analysis (pure Dart); the band of text
/// under each row of flags is enlarged on a sheet the text reader reads at
/// once, and its words are brought back to the page.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:image/image.dart' as img;

import 'colour_table.dart';
import 'marker_reader.dart';
import 'page_analysis.dart';

/// Height of a flag, as fractions of the page height.
const flagMinHeight = 0.008;
const flagMaxHeight = 0.025;

/// Flags of the page: notched box outlines holding a mark (the letter),
/// in pixels.
List<Blob> findFlags(PageBitmap page, List<Blob> blobs) {
  final minH = flagMinHeight * page.height;
  final maxH = flagMaxHeight * page.height;
  final candidates = [
    for (final b in blobs)
      if (b.height >= minH &&
          b.height <= maxH &&
          b.width >= b.height * 1.4 &&
          b.width <= b.height * 3.4 &&
          b.density <= 0.5 &&
          isFlag(page, b))
        b,
  ];
  // A flag holds its letter.
  return [
    for (final f in candidates)
      if (letterOf(f, blobs) != null) f,
  ];
}

/// The box of the letter in [flag]: the blobs inside its left part, at
/// least half as tall as the flag. Null when there is none.
Rect? letterOf(Blob flag, List<Blob> blobs) {
  Rect? box;
  for (final m in blobs) {
    if (!identical(m, flag) &&
        m.left > flag.left &&
        m.right < flag.left + flag.width * 0.7 &&
        m.top > flag.top &&
        m.bottom < flag.bottom &&
        m.height >= flag.height * 0.45) {
      final r = Rect.fromLTRB(
        m.left.toDouble(),
        m.top.toDouble(),
        m.right + 1.0,
        m.bottom + 1.0,
      );
      box = box?.expandToInclude(r) ?? r;
    }
  }
  return box;
}

/// Whether the outline [b] has a flag's shape: a full left side, top and
/// bottom lines, and a notch on its right (paper in the middle of the right
/// edge, ink at its top and bottom corners).
bool isFlag(PageBitmap page, Blob b) {
  final depth = math.max(3, b.height ~/ 10);
  // Top, bottom and left sides drawn (thin lines, maybe slightly tilted:
  // ink anywhere in a strip along the side).
  if (sideInk(page, b, FlagSide.top, depth) < 0.8 ||
      sideInk(page, b, FlagSide.bottom, depth) < 0.8 ||
      sideInk(page, b, FlagSide.left, depth) < 0.8) {
    return false;
  }
  final w = b.width, h = b.height;
  final edge = math.max(2, w ~/ 12);
  // The notch: the right edge's middle is paper…
  final middle = inkShare(
    page,
    b.right - edge + 1,
    b.top + h * 2 ~/ 5,
    edge,
    h ~/ 5,
  );
  if (middle > 0.1) return false;
  // …its corners are ink (the tips of the flag).
  final topTip = inkShare(page, b.right - edge + 1, b.top, edge, h ~/ 5);
  final bottomTip = inkShare(
    page,
    b.right - edge + 1,
    b.bottom - h ~/ 5 + 1,
    edge,
    h ~/ 5,
  );
  return topTip > 0.05 && bottomTip > 0.05;
}

/// A side of a flag outline.
enum FlagSide { top, bottom, left }

/// Share of the middle of a side of [b] with ink in the [depth] pixels
/// along that side.
double sideInk(PageBitmap page, Blob b, FlagSide side, int depth) {
  var ink = 0, all = 0;
  if (side == FlagSide.left) {
    for (var y = b.top + b.height ~/ 4; y <= b.bottom - b.height ~/ 4; y++) {
      all++;
      for (var x = b.left; x < b.left + depth; x++) {
        if (page.isInk(x, y)) {
          ink++;
          break;
        }
      }
    }
  } else {
    // The middle of the box part (the notch takes the right third).
    for (var x = b.left + b.width ~/ 6; x <= b.left + b.width ~/ 2; x++) {
      all++;
      for (var k = 0; k < depth; k++) {
        final y = side == FlagSide.top ? b.top + k : b.bottom - k;
        if (page.isInk(x, y)) {
          ink++;
          break;
        }
      }
    }
  }
  return all == 0 ? 0 : ink / all;
}

/// A band of the page enlarged on the sheet: [page] where it is on the page
/// (pixels), [top] where it starts on the sheet, [scale] its enlargement.
typedef SheetBand = ({Rect page, double top, double scale});

/// What the image analysis found of a table of flags on a page.
class FlagScan {
  const FlagScan({
    required this.width,
    required this.height,
    required this.flags,
    required this.sheet,
    required this.bands,
    this.letterCells = const [],
  });

  /// Page size in pixels.
  final int width;
  final int height;

  /// Flags in reading order: row by row, left to right.
  final List<Blob> flags;

  /// The bands holding the flags and the text under them, enlarged (PNG).
  final Uint8List sheet;
  final List<SheetBand> bands;

  /// Where the letter of each flag (in [flags] order) is copied on the
  /// sheet, alone, on a line of its own under the bands.
  final List<Rect> letterCells;

  /// The letter read in each cell of [letterCells] ('' when none). A word
  /// over several cells (letters read together, "ABC") gives each cell the
  /// character above it.
  List<String> lettersFrom(List<ReadWord> sheetWords) {
    final letters = List.filled(letterCells.length, '');
    for (final w in sheetWords) {
      final text = w.text.replaceAll(RegExp(r'\s'), '');
      if (text.isEmpty) continue;
      // The cells the word covers most, one per character, left to right:
      // the reader's box does not always match the letters' own widths.
      final overlaps =
          [
            for (final (i, cell) in letterCells.indexed)
              if (cell.top <= w.box.center.dy && w.box.center.dy <= cell.bottom)
                (
                  cell: i,
                  width:
                      math.min(cell.right, w.box.right) -
                      math.max(cell.left, w.box.left),
                ),
          ].where((o) => o.width > 0).toList()..sort(
            (a, b) => b.width.compareTo(a.width),
          );
      final cells = [for (final o in overlaps.take(text.length)) o.cell]
        ..sort();
      for (final (k, i) in cells.indexed) {
        if (letters[i].isEmpty) letters[i] = text[k];
      }
    }
    return [for (final l in letters) _asLetter(l)];
  }

  /// Words read on the sheet, brought back to the page (pixels). Words
  /// outside every band are dropped.
  List<ReadWord> pageWords(List<ReadWord> sheetWords) => [
    for (final w in sheetWords)
      if (_bandOf(w.box.center) case final band?)
        (
          text: w.text,
          box: Rect.fromLTRB(
            band.page.left + w.box.left / band.scale,
            band.page.top + (w.box.top - band.top) / band.scale,
            band.page.left + w.box.right / band.scale,
            band.page.top + (w.box.bottom - band.top) / band.scale,
          ),
        ),
  ];

  SheetBand? _bandOf(Offset p) {
    for (final b in bands) {
      if (p.dy >= b.top && p.dy < b.top + b.page.height * b.scale) return b;
    }
    return null;
  }
}

/// Fewest flags for a page to be taken for a colour table.
const minFlags = 5;

/// Lines of text kept under a row of flags, in flag heights.
const _bandDepth = 2.3;

/// Height of a flag on the sheet, in pixels: the text under it is then
/// tall enough for the text reader.
const _flagOnSheet = 84.0;

/// Height of a letter copied alone on the sheet, in pixels.
const _letterOnSheet = 90;

/// Looks for a table of flags on a page image. Null when there is none.
/// Heavy: run it in a background isolate.
FlagScan? scanFlagTable(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) throw const FormatException('Image illisible');
  final page = PageBitmap.fromImage(image);
  final blobs = findBlobs(page);
  final flags = findFlags(page, blobs);
  if (flags.length < minFlags) return null;
  final rows = flagRowsOf(flags);
  final ordered = [for (final row in rows) ...row];
  final h = ([for (final f in flags) f.height]..sort())[flags.length ~/ 2];
  final scale = _flagOnSheet / h;

  final bands = <SheetBand>[];
  final crops = <img.Image>[];
  var sheetTop = 0.0;
  for (final row in rows) {
    final top = math.max(0, row.map((f) => f.top).reduce(math.min) - h ~/ 3);
    final bottom = math.min(
      page.height,
      row.map((f) => f.bottom).reduce(math.max) + (h * _bandDepth).round(),
    );
    final band = Rect.fromLTRB(
      0,
      top.toDouble(),
      page.width.toDouble(),
      bottom.toDouble(),
    );
    final crop = img.copyCrop(
      image,
      x: 0,
      y: top,
      width: page.width,
      height: bottom - top,
    );
    crops.add(
      img.copyResize(
        img.grayscale(crop),
        width: (page.width * scale).round(),
        interpolation: img.Interpolation.linear,
      ),
    );
    bands.add((page: band, top: sheetTop, scale: scale));
    sheetTop += crops.last.height + 24;
  }
  // The letters alone, well apart on one line: the text reader reads them
  // as words, which it does better than a letter in a box.
  final letters = <img.Image>[];
  for (final f in ordered) {
    final box = letterOf(f, blobs)!.inflate(2);
    final crop = img.copyCrop(
      image,
      x: math.max(0, box.left.round()),
      y: math.max(0, box.top.round()),
      width: box.width.round(),
      height: box.height.round(),
    );
    letters.add(
      img.copyResize(
        img.grayscale(crop),
        height: _letterOnSheet,
        interpolation: img.Interpolation.linear,
      ),
    );
  }
  const gap = _letterOnSheet * 1.0;
  final lettersTop = sheetTop + gap / 2;
  final letterCells = <Rect>[];
  var x = gap / 2;
  for (final l in letters) {
    letterCells.add(
      Rect.fromLTWH(x - gap / 2, lettersTop - gap / 2, l.width + gap, gap * 2),
    );
    x += l.width + gap;
  }
  final sheet = img.Image(
    width: math.max(crops.map((c) => c.width).reduce(math.max), x.round()),
    height: (lettersTop + _letterOnSheet + gap / 2).round(),
    numChannels: 1,
  )..clear(img.ColorRgb8(255, 255, 255));
  for (final (i, c) in crops.indexed) {
    img.compositeImage(sheet, c, dstY: bands[i].top.round());
  }
  for (final (i, l) in letters.indexed) {
    img.compositeImage(
      sheet,
      l,
      dstX: (letterCells[i].left + gap / 2).round(),
      dstY: lettersTop.round(),
    );
  }
  return FlagScan(
    width: page.width,
    height: page.height,
    flags: ordered,
    sheet: img.encodePng(sheet),
    bands: bands,
    letterCells: letterCells,
  );
}

/// Flags grouped by row of the table (tops less than half a flag apart),
/// rows top to bottom, each left to right.
List<List<Blob>> flagRowsOf(List<Blob> flags) {
  final sorted = [...flags]..sort((a, b) => a.top - b.top);
  final rows = <List<Blob>>[];
  for (final f in sorted) {
    if (rows.isNotEmpty && (f.top - rows.last.first.top) < f.height / 2) {
      rows.last.add(f);
    } else {
      rows.add([f]);
    }
  }
  for (final row in rows) {
    row.sort((a, b) => a.left - b.left);
  }
  return rows;
}

/// The rows of a table of flags: for each flag (in reading order), its
/// letter and the Revell code under it, from the words read around the
/// flags ([words], in page pixels). [letters], when given, are the letters
/// read alone, in reading order; else the words in the flags count. A
/// code not read is ''. Letters not read are guessed from their
/// neighbours, or are A, B, C… when none was read.
List<TableRow> flagTableRows(
  List<Blob> flags,
  List<ReadWord> words,
  int width,
  int height, {
  List<String>? letters,
}) {
  final rows = flagRowsOf(flags);
  final ordered = [for (final row in rows) ...row];
  final read = [
    for (final (i, f) in ordered.indexed)
      (letters != null && i < letters.length && letters[i].isNotEmpty)
          ? letters[i]
          : _letterIn(f, words),
  ];
  final guessed = read.every((l) => l.isEmpty)
      ? [
          for (var i = 0; i < read.length; i++)
            i < 26 ? String.fromCharCode(65 + i) : '',
        ]
      : _fillLetterGaps(read);
  final codes = <Blob, String>{};
  for (final row in rows) {
    codes.addAll(_codesUnder(row, words));
  }
  return [
    for (final (i, f) in ordered.indexed)
      TableRow(
        number: null,
        label: guessed[i],
        code: codes[f] ?? '',
        others: null,
        box: (
          left: f.left / width,
          top: f.top / height,
          width: f.width / width,
          height: f.height / height,
        ),
      ),
  ];
}

/// The letter read in a flag ('' when none): the first capital of the words
/// whose centre is inside it. A lone stroke is an "I".
String _letterIn(Blob flag, List<ReadWord> words) {
  final rect = Rect.fromLTRB(
    flag.left - 2.0,
    flag.top - 2.0,
    flag.right + 2.0,
    flag.bottom + 2.0,
  );
  final text = [
    for (final w in words)
      if (rect.contains(w.box.center)) w.text,
  ].join();
  final letter = RegExp('[A-Z]').firstMatch(text)?.group(0);
  if (letter != null) return letter;
  if (RegExp(r'^[\[(]?[1l|!][<«(]?$').hasMatch(text.trim())) return 'I';
  return '';
}

/// A character read alone as a letter: capitals kept, a lone stroke is an
/// "I", a "0" an "O"; anything else is not read ('').
String _asLetter(String c) {
  if (RegExp('^[A-Z]\$').hasMatch(c)) return c;
  if (RegExp(r'^[1l|!\]\[]$').hasMatch(c)) return 'I';
  if (c == '0') return 'O';
  final upper = c.toUpperCase();
  return RegExp('^[A-Z]\$').hasMatch(upper) ? upper : '';
}

/// Fills a letter not read between two read ones when the alphabet allows
/// a single one there ("B", "", "D" → "C"), and at the ends next to a read
/// one.
List<String> _fillLetterGaps(List<String> letters) {
  final out = [...letters];
  String shift(String l, int by) => String.fromCharCode(l.codeUnitAt(0) + by);
  bool valid(String l) => RegExp('^[A-Z]\$').hasMatch(l);
  for (var i = 0; i < out.length; i++) {
    if (out[i].isNotEmpty) continue;
    final before = i > 0 ? out[i - 1] : '';
    final after = i + 1 < out.length ? letters[i + 1] : '';
    if (before.isNotEmpty && (after.isEmpty || after == shift(before, 2))) {
      final l = shift(before, 1);
      if (valid(l)) out[i] = l;
    } else if (before.isEmpty && after.isNotEmpty) {
      final l = shift(after, -1);
      if (valid(l)) out[i] = l;
    }
  }
  return out;
}

/// A number read in a word ("99", "302,", "3O2", or stuck to its word,
/// "glänzend7"): only words holding a digit count, so that names are not
/// taken for codes.
int? _numberIn(String text) {
  // A "0" read as a closing bracket ("9)" for "90").
  var t = text
      .replaceAll(RegExp(r'[,;:.]'), '')
      .replaceFirst(RegExp(r'(?<=[0-9])\)$'), '0')
      .replaceAll(RegExp(r'[)(]'), '');
  if (!RegExp('[0-9]').hasMatch(t)) return null;
  // A short word is a code alone: "$02" for "302", "30t" for "301".
  if (t.length <= 4) t = t.replaceAll(r'$', '3').replaceAll('t', '1');
  final whole = parseNumber(t, maxDigits: 4);
  if (whole != null) return whole;
  final tail = RegExp(r'\p{L}([0-9]{1,4})$', unicode: true).firstMatch(t);
  return tail == null ? null : int.tryParse(tail.group(1)!);
}

/// A percent sign as read: "%", or "0/0", "o/o", "°/o".
const _percentSign = r'(?:%|[0o°]/[0o])';

/// The share of a word read as a percentage ("50%", "500/0" for "50 %",
/// "+50%"); null when it is not one.
int? _shareIn(String text) {
  final m = RegExp(
    r'^\+?\s*([0-9]{1,3})\s*'
    '$_percentSign'
    r'$',
  ).firstMatch(text.trim());
  return m == null ? null : int.parse(m.group(1)!);
}

/// Whether a word is a percent sign alone.
bool _isPercentSign(String text) =>
    RegExp('^$_percentSign\$').hasMatch(text.trim());

/// The order of a coat ("1.", "2.", "l." read for "1."); null otherwise.
int? _coatIn(String text) {
  final t = text.trim();
  if (!RegExp(r'^[1-9lI|]\.$|^[1-9]$').hasMatch(t)) return null;
  return parseNumber(t.replaceAll('.', ''), maxDigits: 1);
}

/// Words of one line of text: those whose centre is within [tolerance]
/// pixels of [y].
List<ReadWord> _lineAt(List<ReadWord> words, double y, double tolerance) => [
  for (final w in words)
    if ((w.box.center.dy - y).abs() <= tolerance) w,
]..sort((a, b) => a.box.left.compareTo(b.box.left));

/// A mark next to a flag telling its colour is made of several paints:
/// a share ("95 %") or a coat's order ("1.", "2.").
typedef _Part = ({ReadWord word, int value, bool isShare});

/// The code under each flag of a [row]: the last number on the first line
/// of its column. A flag with shares around it ("95 % [A< 5 %", or
/// "50% + 50%" under it in big type) is a mix: "302 + 91 (95/5)", the
/// numbers of its first line. A flag between "1." and "2." is painted in
/// two coats: "99 puis 731".
Map<Blob, String> _codesUnder(List<Blob> row, List<ReadWord> words) {
  final h = ([for (final f in row) f.height]..sort())[row.length ~/ 2];
  final fw = ([for (final f in row) f.width]..sort())[row.length ~/ 2];
  final top = row.map((f) => f.top).reduce(math.min) - h / 3;
  final bottom = row.map((f) => f.bottom).reduce(math.max) + h * _bandDepth;
  bool inFlag(ReadWord w) =>
      row.any((f) => f.contains(w.box.center.dx, w.box.center.dy));
  final band = [
    for (final w in words)
      if (w.box.center.dy > top && w.box.center.dy < bottom && !inFlag(w)) w,
  ]..sort((a, b) => a.box.left.compareTo(b.box.left));
  if (band.isEmpty) return const {};
  final heights = [for (final w in band) w.box.height]..sort();
  final textHeight = heights[heights.length ~/ 2];
  // Marks beside the flags: shares and coats ("95 % [A< 5 %", "1. [D< 2.")
  // stand level with them, codes under them.
  final flagLine = (
    top: row.map((f) => f.top).reduce(math.min) - h * 0.2,
    bottom: row.map((f) => f.bottom).reduce(math.max) + h * 0.2,
  );

  // Shares and coats: "95%", "95" then "%", a number in big type, "1.".
  final parts = <ReadWord, _Part>{};
  for (final (i, w) in band.indexed) {
    final text = w.text.trim();
    final onFlagLine =
        w.box.center.dy >= flagLine.top && w.box.center.dy <= flagLine.bottom;
    if (_shareIn(text) case final share?) {
      parts[w] = (word: w, value: share, isShare: true);
      continue;
    }
    if (onFlagLine && _coatIn(text) != null) {
      parts[w] = (word: w, value: _coatIn(text)!, isShare: false);
      continue;
    }
    final n = _numberIn(text.replaceAll('+', ''));
    if (n == null || n > 100) continue;
    final next = band
        .skip(i + 1)
        .where(
          (o) =>
              (o.box.center.dy - w.box.center.dy).abs() < textHeight * 0.6 &&
              o.box.left - w.box.right < textHeight * 1.5,
        )
        .firstOrNull;
    if ((next != null && _isPercentSign(next.text)) ||
        w.box.height > textHeight * 1.35) {
      parts[w] = (word: w, value: n, isShare: true);
    }
  }

  Blob nearest(double x) => row.reduce(
    (a, b) =>
        ((a.left + a.right) / 2 - x).abs() <= ((b.left + b.right) / 2 - x).abs()
        ? a
        : b,
  );
  final partsOf = <Blob, List<_Part>>{};
  for (final p in parts.values) {
    partsOf.putIfAbsent(nearest(p.word.box.center.dx), () => []).add(p);
  }
  // A flag's column of text starts at its group: its first share or coat
  // mark, or the flag itself.
  final starts = [
    for (final f in row)
      [
        f.left.toDouble(),
        for (final p in partsOf[f] ?? const <_Part>[]) p.word.box.left,
      ].reduce(math.min),
  ];
  Blob columnOf(double left) {
    var column = row.first;
    for (final (i, f) in row.indexed) {
      if (starts[i] <= left + fw * 0.5) column = f;
    }
    return column;
  }

  final columns = <Blob, List<ReadWord>>{};
  for (final w in band) {
    if (parts.containsKey(w) ||
        _isPercentSign(w.text) ||
        w.text.trim() == '+') {
      continue;
    }
    columns.putIfAbsent(columnOf(w.box.left), () => []).add(w);
  }

  final codes = <Blob, String>{};
  for (final f in row) {
    final column = columns[f];
    if (column == null) continue;
    final first = column.reduce(
      (a, b) => a.box.center.dy <= b.box.center.dy ? a : b,
    );
    final line = _lineAt(column, first.box.center.dy, textHeight * 0.6);
    final numbers = [for (final w in line) ?_numberIn(w.text)];
    final marks = [...?partsOf[f]]
      ..sort((a, b) => a.word.box.left.compareTo(b.word.box.left));
    if (marks.isNotEmpty && numbers.length >= 2) {
      codes[f] = _severalPaints(numbers, marks, f);
    } else if (marks.length >= 2 || numbers.length >= 2) {
      // Several paints, but their codes were not all read.
      codes[f] = '';
    } else if (numbers.isNotEmpty) {
      codes[f] = '${numbers.last}';
    }
  }
  return codes;
}

/// The code of a colour made of several paints, from the [numbers] of its
/// first line (left to right) and the [marks] read around its [flag]: coats
/// ("99 puis 752"), or a mix ("302 + 91 (95/5)"). One share read of two is
/// enough: the other makes up 100 %. '' when they do not match.
String _severalPaints(List<int> numbers, List<_Part> marks, Blob flag) {
  if (marks.every((m) => !m.isShare)) return coatsCode(numbers);
  final shares = [
    for (final m in marks)
      if (m.isShare) m,
  ];
  if (shares.length == numbers.length) {
    return mixCode(numbers, [for (final m in shares) m.value]);
  }
  if (shares.length == 1 && numbers.length == 2) {
    final share = shares.single;
    final other = 100 - share.value;
    if (other <= 0) return '';
    final first = share.word.box.center.dx < (flag.left + flag.right) / 2;
    return mixCode(
      numbers,
      first ? [share.value, other] : [other, share.value],
    );
  }
  return '';
}

/// "302 + 91 (95/5)": the codes of a mix and their shares.
String mixCode(List<int> codes, List<int> shares) =>
    '${codes.join(' + ')} (${shares.join('/')})';

/// "99 puis 731": the codes of a colour painted in coats, in order.
String coatsCode(List<int> codes) => codes.join(' puis ');

/// Whether a table code is a mix of paints.
bool isMixCode(String code) => code.contains('+');

/// Whether a table code is made of coats of several paints.
bool isCoatsCode(String code) => code.contains(' puis ');
