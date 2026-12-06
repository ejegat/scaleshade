/// Reading the manual's colour table (brick 7b).
///
/// The table lists the colour codes printed the same way as next to the
/// parts (Platz: a small black box with a white number). Its first column
/// is a run of such boxes, one under the other at a regular pitch: that is
/// how the table is found. The codes are then read on a contact sheet, like
/// the step numbers. Pure Dart up to the text reader.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'marker_reader.dart';
import 'page_analysis.dart';
import 'step_detection.dart';

/// How a manual prints its colour codes.
enum CodeStyle {
  /// A number in a small black box, "28" for Mr. Color C28 (Platz, NuNu).
  boxedNumbers,

  /// The code written out, "XF-16" (Tamiya).
  writtenCodes,

  /// A letter in a flag (a notched box), "A" for Revell 99: the table gives
  /// each letter its code (Revell).
  letterFlags,
}

/// Conventions of a manual's colour codes.
class ColourCodeProfile {
  const ColourCodeProfile({
    required this.name,
    required this.style,
    required this.paintBrand,
    this.minHeight = 0,
    this.maxHeight = 0,
    this.codePrefix = '',
  });

  final String name;
  final CodeStyle style;

  /// Height of a code box, as fractions of the page height (boxed numbers).
  final double minHeight;
  final double maxHeight;

  /// Turns the number printed into the catalogue code: "28" → "C28".
  final String codePrefix;

  /// Brand of the paints the codes refer to, in the catalogue.
  final String paintBrand;

  static const platz = ColourCodeProfile(
    name: 'Platz / NuNu',
    style: CodeStyle.boxedNumbers,
    minHeight: 0.008,
    maxHeight: 0.018,
    codePrefix: 'C',
    paintBrand: 'Mr. Hobby',
  );

  static const tamiya = ColourCodeProfile(
    name: 'Tamiya',
    style: CodeStyle.writtenCodes,
    paintBrand: 'Tamiya',
  );

  static const revell = ColourCodeProfile(
    name: 'Revell',
    style: CodeStyle.letterFlags,
    paintBrand: 'Revell',
  );

  static const all = [platz, tamiya, revell];

  /// The profile of a kit maker's manuals; null for a maker whose format is
  /// not known: Eric then chooses it.
  static ColourCodeProfile? forManufacturer(String manufacturer) {
    final maker = manufacturer.toLowerCase();
    if (maker.contains('tamiya')) return tamiya;
    if (maker.contains('revell')) return revell;
    if (maker.contains('platz') || maker.contains('nunu')) return platz;
    return null;
  }

  /// The profile of a kit: its maker's, or else the one its colour table
  /// was read with, as its rows show (a letter printed: Revell; a code
  /// written with a dash: Tamiya). Platz when nothing tells.
  static ColourCodeProfile forKit(
    String manufacturer,
    Iterable<({String code, String? label})> rows,
  ) {
    if (forManufacturer(manufacturer) case final p?) return p;
    for (final r in rows) {
      if (RegExp(r'^[A-Z]$').hasMatch(r.label ?? '')) return revell;
      if (r.code.contains('-')) return tamiya;
    }
    return platz;
  }

  /// Whether the mark printed next to the parts differs from the catalogue
  /// code (a letter for a code): Eric then checks both.
  bool get hasLabels => style == CodeStyle.letterFlags;

  /// The catalogue code of a printed number.
  String catalogueCode(int number) => '$codePrefix$number';

  /// The catalogue code for what Eric typed: a bare number takes the
  /// prefix ("28" → "C28"), a Tamiya code its dash ("xf16" → "XF-16"),
  /// anything else is kept, upper case.
  String normalise(String input) {
    final text = input.trim().toUpperCase();
    final n = int.tryParse(text);
    if (n != null && n > 0 && style == CodeStyle.boxedNumbers) {
      return catalogueCode(n);
    }
    final written = RegExp(r'^([A-Z]{1,2})\s*-?\s*([0-9]{1,3})$')
        .firstMatch(text);
    if (written != null && style == CodeStyle.writtenCodes) {
      return '${written.group(1)}-${written.group(2)}';
    }
    return text;
  }
}

/// What the image analysis found of a colour table on a page.
class TableScan {
  const TableScan({
    required this.width,
    required this.height,
    required this.boxes,
    required this.gapsAfter,
    required this.sheet,
    required this.cells,
    required this.shapes,
  });

  /// Page size in pixels.
  final int width;
  final int height;

  /// Code boxes of the table's first column, top to bottom, in pixels.
  final List<Blob> boxes;

  /// Indexes of the boxes followed by a gap of about one row: a code there
  /// was not found.
  final List<int> gapsAfter;

  /// Contact sheet of [boxes] (PNG), cell of each box, shape guesses.
  final Uint8List sheet;
  final List<Rect> cells;
  final List<int?> shapes;

  FracRect fraction(Blob b) => (
    left: b.left / width,
    top: b.top / height,
    width: b.width / width,
    height: b.height / height,
  );

  /// The table's area on the page: its first column of codes and the rows
  /// they head, as fractions of the page.
  FracRect get area {
    final top = boxes.first.top, bottom = boxes.last.bottom;
    final left = boxes.map((b) => b.left).reduce(math.min);
    final rowHeight = (bottom - top) / boxes.length;
    final t = math.max(0.0, top - rowHeight * 0.6) / height;
    final b = math.min(height * 1.0, bottom + rowHeight * 0.6) / height;
    final l = math.max(0.0, left - rowHeight * 2) / width;
    return (left: l, top: t, width: 0.98 - l, height: b - t);
  }
}

/// Fewest boxes found as blobs for a column to be taken for a colour table.
const minTableRows = 5;

/// Looks for a colour table on a page image. Null when there is none.
/// Heavy: run it in a background isolate.
TableScan? scanColourTable(Uint8List bytes, ColourCodeProfile profile) {
  final page = PageBitmap.decode(bytes);
  final boxes = findFilledBoxes(
    page,
    findBlobs(page),
    minHeight: profile.minHeight,
    maxHeight: profile.maxHeight,
    minAspect: 0.5,
    maxAspect: 1.8,
    fullSides: 2,
  );
  final found = findCodeColumn(boxes);
  if (found == null) return null;
  final column = completeColumn(page, found.boxes);
  final sheet = contactSheet(page, column.boxes);
  return TableScan(
    width: page.width,
    height: page.height,
    boxes: column.boxes,
    gapsAfter: column.gapsAfter,
    sheet: sheet.png,
    cells: sheet.cells,
    shapes: sheet.shapes,
  );
}

/// Fills the rows of a column whose box was not found as a blob (a box
/// touching the table's lines merges with them): every place one row apart
/// from the next box, between the boxes found and beyond both ends, is
/// checked on the page; a dark square there is a box. Rows left empty
/// inside the column are reported in `gapsAfter`.
({List<Blob> boxes, List<int> gapsAfter}) completeColumn(
  PageBitmap page,
  List<Blob> column,
) {
  final widths = [for (final b in column) b.width]..sort();
  final heights = [for (final b in column) b.height]..sort();
  final w = widths[widths.length ~/ 2], h = heights[heights.length ~/ 2];
  final lefts = [for (final b in column) b.left]..sort();
  final left = lefts[lefts.length ~/ 2];
  final gaps = [
    for (var i = 1; i < column.length; i++) column[i].top - column[i - 1].top,
  ]..sort();
  final pitch = gaps.first;

  /// The box around [top] (± a third of a row), if the place is dark.
  Blob? boxNear(int top) {
    var bestTop = top, bestInk = 0.0;
    for (var t = top - pitch ~/ 3; t <= top + pitch ~/ 3; t++) {
      final ink = inkShare(page, left, t, w, h);
      if (ink > bestInk) (bestInk, bestTop) = (ink, t);
    }
    if (bestInk < 0.45) return null;
    // A box stands out from its row: paper on at least one side, where a
    // title band runs on. (A prefix such as "MC" may sit on its left; a
    // three-digit box is wider than the others.)
    final side = math.max(3, w ~/ 2);
    if (inkShare(page, left - side - 2, bestTop, side, h) > 0.3 &&
        inkShare(page, left + w + side, bestTop, side, h) > 0.3) {
      return null;
    }
    // A three-digit box is wider: follow its ink sideways.
    var l = left, r = left + w - 1;
    while (l > 0 && inkShare(page, l - 1, bestTop, 1, h) >= 0.7) {
      l--;
    }
    while (r < page.width - 1 && inkShare(page, r + 1, bestTop, 1, h) >= 0.7) {
      r++;
    }
    return Blob(l, bestTop, r, bestTop + h - 1, (bestInk * w * h).round());
  }

  final boxes = <Blob>[column.first];
  final gapsAfter = <int>[];
  for (final next in column.skip(1)) {
    final rows = ((next.top - boxes.last.top) / pitch).round();
    for (var k = 1; k < rows; k++) {
      final b = boxNear(boxes.last.top + pitch);
      if (b == null) {
        gapsAfter.add(boxes.length - 1);
        break;
      }
      boxes.add(b);
    }
    boxes.add(next);
  }
  // Beyond the ends, while there are boxes.
  while (true) {
    final b = boxNear(boxes.last.top + pitch);
    if (b == null || b.bottom >= page.height) break;
    boxes.add(b);
  }
  while (boxes.first.top - pitch >= 0) {
    final b = boxNear(boxes.first.top - pitch);
    if (b == null) break;
    boxes.insert(0, b);
    for (var i = 0; i < gapsAfter.length; i++) {
      gapsAfter[i]++;
    }
  }
  return (boxes: boxes, gapsAfter: gapsAfter);
}

/// The longest column of [boxes] stacked at a regular pitch (the first
/// column of a colour table), with the places where one row seems to be
/// missing. Null when no column has [minTableRows] boxes.
({List<Blob> boxes, List<int> gapsAfter})? findCodeColumn(List<Blob> boxes) {
  ({List<Blob> boxes, List<int> gapsAfter})? best;
  final used = <Blob>{};
  final byTop = [...boxes]..sort((a, b) => a.top - b.top);
  for (final seed in byTop) {
    if (used.contains(seed)) continue;
    // Boxes whose centre lines up with the seed's, within half a box.
    final cx = (seed.left + seed.right) / 2;
    final column = [
      for (final b in byTop)
        if (((b.left + b.right) / 2 - cx).abs() <= seed.height * 0.6 &&
            (b.height - seed.height).abs() <= seed.height * 0.25)
          b,
    ];
    used.addAll(column);
    final run = _regularRun(column);
    if (run != null &&
        run.boxes.length >= minTableRows &&
        (best == null || run.boxes.length > best.boxes.length)) {
      best = run;
    }
  }
  return best;
}

/// The longest run of [column] (sorted top to bottom) with a regular pitch:
/// consecutive boxes one row apart, or two rows when one was missed.
({List<Blob> boxes, List<int> gapsAfter})? _regularRun(List<Blob> column) {
  if (column.length < 2) return null;
  final gaps = [
    for (var i = 1; i < column.length; i++) column[i].top - column[i - 1].top,
  ];
  // The row pitch: the smallest gap that several gaps share.
  final sorted = [...gaps]..sort();
  final pitch = sorted[sorted.length ~/ 4];
  final h = column.first.height;
  if (pitch < h * 1.05 || pitch > h * 3) return null;

  // One row apart, or up to three when boxes were missed.
  bool regular(int gap) {
    final rows = (gap / pitch).round();
    return rows >= 1 && rows <= 3 && (gap - pitch * rows).abs() <= pitch * 0.2;
  }

  ({List<Blob> boxes, List<int> gapsAfter})? best;
  var start = 0;
  var missing = <int>[];
  for (var i = 1; i <= column.length; i++) {
    if (i < column.length && regular(gaps[i - 1])) {
      if ((gaps[i - 1] / pitch).round() > 1) missing.add(i - 1 - start);
      continue;
    }
    final run = column.sublist(start, i);
    if (best == null || run.length > best.boxes.length) {
      best = (boxes: run, gapsAfter: missing);
    }
    start = i;
    missing = <int>[];
  }
  return best;
}

/// A row of the table as read: the code number, the other codes of the
/// same row (other ranges, for information) and the box it is printed in.
class TableRow {
  const TableRow({
    required this.number,
    required this.others,
    required this.box,
    this.code,
    this.label,
  });

  /// Null when the code could not be read.
  final int? number;

  /// The code written out (Tamiya, Revell), when there is no number.
  final String? code;

  /// The mark printed next to the parts when it is not the code: the
  /// letter of a flag (Revell).
  final String? label;
  final String? others;
  final FracRect box;
}

/// The rows of a scanned table: the codes read on its contact sheet
/// ([sheetWords]) and the other codes printed on the same rows, from the
/// words of the whole page ([pageWords], in page pixels).
List<TableRow> tableRows(
  TableScan scan,
  List<ReadWord> sheetWords,
  List<ReadWord> pageWords,
) {
  final texts = cellTexts(scan.cells, sheetWords);
  return [
    for (var i = 0; i < scan.boxes.length; i++)
      TableRow(
        number:
            parseNumber(texts[i], maxDigits: 3) ??
            (texts[i].trim().isEmpty ? scan.shapes[i] : null),
        others: otherCodes(scan.boxes[i], pageWords),
        box: scan.fraction(scan.boxes[i]),
      ),
  ];
}

/// Codes of other ranges printed on the row of [box], left to right:
/// "H18" (Aqueous) and four-digit numbers (Model Master). Null when none.
String? otherCodes(Blob box, List<ReadWord> pageWords) {
  final rowWords = [
    for (final w in pageWords)
      if (w.box.center.dy >= box.top - box.height * 0.3 &&
          w.box.center.dy <= box.bottom + box.height * 0.3 &&
          w.box.left > box.right)
        w,
  ]..sort((a, b) => a.box.left.compareTo(b.box.left));
  final line = rowWords.map((w) => w.text).join(' ');
  final codes = [
    for (final m in RegExp(
      r'\bH\s*[\[|(]?\s*(\d{1,3})\b|\b(\d{4})\b',
    ).allMatches(line))
      m.group(1) != null ? 'H${m.group(1)}' : m.group(2)!,
  ];
  return codes.isEmpty ? null : codes.join(' · ');
}

/// Tamiya paint ranges, as their codes begin.
const _tamiyaRanges = r'XF|X|TS|LP|AS|PS';

/// A Tamiya code in read text, maybe in brackets (an alternative paint):
/// the usual confusions of letters for digits fixed.
final _tamiyaCode = RegExp(
  '(\\()?\\b($_tamiyaRanges)\\s?[-‐–]\\s?([0-9OoIl]{1,3})(?![0-9])(\\))?',
);

/// A colour code written out on the page, as read.
typedef WrittenCode = ({String code, bool alternative, Rect box});

/// The Tamiya codes in [words]: each code with its box (in page pixels)
/// and whether it is an alternative in brackets, "(X-18)". A code split
/// over two words ("XF-" "16") is joined.
List<WrittenCode> writtenCodes(List<ReadWord> words) {
  final found = <WrittenCode>[];
  for (var i = 0; i < words.length; i++) {
    var text = words[i].text;
    var box = words[i].box;
    if (RegExp('^\\(?($_tamiyaRanges)[-‐–]?\$').hasMatch(text) &&
        i + 1 < words.length &&
        (words[i + 1].box.left - box.right).abs() < box.height) {
      text = '$text${words[i + 1].text}';
      box = box.expandToInclude(words[i + 1].box);
      i++;
    }
    for (final m in _tamiyaCode.allMatches(text)) {
      final digits = m
          .group(3)!
          .replaceAll(RegExp('[Oo]'), '0')
          .replaceAll(RegExp('[Il]'), '1');
      // The code's own part of a word read with what follows it.
      final share = text.isEmpty ? 1.0 : 1 / text.length;
      final left = box.left + box.width * m.start * share;
      final width = math.max(box.height, box.width * (m.end - m.start) * share);
      found.add((
        code: '${m.group(2)}-${int.parse(digits)}',
        alternative: m.group(1) != null,
        box: Rect.fromLTWH(left, box.top, width, box.height),
      ));
    }
  }
  return found;
}

/// The rows of a table of written codes, in reading order: column by
/// column, top to bottom. An alternative in brackets joins the row above
/// it in its column as an other code. [width] and [height] are the page
/// size in pixels.
List<TableRow> writtenRows(List<WrittenCode> codes, int width, int height) {
  final main = codes.where((c) => !c.alternative).toList();
  if (main.isEmpty) return const [];
  final columns = _columnsOf([for (final c in main) c.box.left], width);
  final order = [for (var i = 0; i < main.length; i++) i]
    ..sort((a, b) {
      final byColumn = columns[a].compareTo(columns[b]);
      return byColumn != 0
          ? byColumn
          : main[a].box.top.compareTo(main[b].box.top);
    });
  final others = <int, List<String>>{};
  for (final alt in codes.where((c) => c.alternative)) {
    // The row just above, nearest on the left.
    int? best;
    var bestScore = double.infinity;
    for (var i = 0; i < main.length; i++) {
      final b = main[i].box;
      final dy = alt.box.top - b.top;
      final dx = (alt.box.left - b.left).abs();
      if (dy < -b.height * 0.5 || dy > b.height * 3 || dx > width * 0.08) {
        continue;
      }
      final score = dy.abs() + dx;
      if (score < bestScore) (best, bestScore) = (i, score);
    }
    if (best != null) others.putIfAbsent(best, () => []).add(alt.code);
  }
  final seen = <String>{};
  return [
    for (final i in order)
      if (seen.add(main[i].code))
        TableRow(
          number: null,
          code: main[i].code,
          others: others[i]?.join(' · '),
          box: (
            left: main[i].box.left / width,
            top: main[i].box.top / height,
            width: main[i].box.width / width,
            height: main[i].box.height / height,
          ),
        ),
  ];
}

/// Column index of each left edge: lefts less than 8 % of the page width
/// apart share a column.
List<int> _columnsOf(List<double> lefts, int width) {
  final sorted = [...lefts]..sort();
  final starts = <double>[];
  for (final l in sorted) {
    if (starts.isEmpty || l - starts.last > width * 0.08) starts.add(l);
  }
  return [for (final l in lefts) starts.lastIndexWhere((s) => s <= l + 0.5)];
}
