import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/features/reading/colour_table.dart';
import 'package:scaleshade/features/reading/flag_table.dart';
import 'package:scaleshade/features/reading/marker_reader.dart';
import 'package:scaleshade/features/reading/page_analysis.dart';

final _black = img.ColorRgb8(0, 0, 0);

/// Draws a Revell flag at [x], [y]: a box outline whose right side is
/// notched, with a "letter" (a bar) inside.
void drawFlag(img.Image page, int x, int y, {int w = 66, int h = 38}) {
  final tipX = x + w - 1, notchX = x + (w * 0.62).round();
  void line(int x1, int y1, int x2, int y2) => img.drawLine(
    page,
    x1: x1,
    y1: y1,
    x2: x2,
    y2: y2,
    color: _black,
    thickness: 2,
  );
  line(x, y, tipX, y);
  line(tipX, y, notchX, y + h ~/ 2);
  line(notchX, y + h ~/ 2, tipX, y + h - 1);
  line(tipX, y + h - 1, x, y + h - 1);
  line(x, y + h - 1, x, y);
  img.fillRect(
    page,
    x1: x + 10,
    y1: y + 8,
    x2: x + 26,
    y2: y + h - 9,
    color: _black,
  );
}

ReadWord word(String text, double left, double top, {double h = 14}) =>
    (text: text, box: Rect.fromLTWH(left, top, 9.0 * text.length, h));

Blob flag(int left, int top, {int w = 66, int h = 38}) =>
    Blob(left, top, left + w - 1, top + h - 1, 400);

void main() {
  group('flag detection', () {
    test('flags are found, not plain boxes, filled boxes or text', () {
      final page = img.Image(width: 1700, height: 2400)
        ..clear(img.ColorRgb8(255, 255, 255));
      for (var i = 0; i < 6; i++) {
        drawFlag(page, 150 + i * 220, 300);
      }
      // A plain box outline with a mark inside: not a flag.
      img.drawRect(
        page,
        x1: 150,
        y1: 600,
        x2: 215,
        y2: 637,
        color: _black,
        thickness: 2,
      );
      img.fillRect(page, x1: 160, y1: 608, x2: 176, y2: 628, color: _black);
      // A filled box (a Platz colour code): not a flag.
      img.fillRect(page, x1: 400, y1: 600, x2: 440, y2: 630, color: _black);

      final bitmap = PageBitmap.fromImage(page);
      final flags = findFlags(bitmap, findBlobs(bitmap));
      expect(flags, hasLength(6));
      expect(flags.every((f) => f.top >= 299 && f.top <= 301), isTrue);

      final scan = scanFlagTable(img.encodePng(page))!;
      // The flag's 2 px outline reaches one pixel out of its drawing.
      for (final (i, f) in scan.flags.indexed) {
        expect((f.left - (150 + i * 220)).abs(), lessThanOrEqualTo(1));
      }
      expect(scan.letterCells, hasLength(6));
      expect(scan.bands, hasLength(1));
    });

    test('fewer than five flags is no table', () {
      final page = img.Image(width: 1700, height: 2400)
        ..clear(img.ColorRgb8(255, 255, 255));
      for (var i = 0; i < 3; i++) {
        drawFlag(page, 150 + i * 220, 300);
      }
      expect(scanFlagTable(img.encodePng(page)), isNull);
    });
  });

  group('flag table reading', () {
    test('codes under the flags, and a mix under its flag (07242)', () {
      // A, B, C (a mix "50% + 50%" in big type), D.
      final flags = [
        flag(170, 300),
        flag(400, 300),
        flag(700, 300),
        flag(950, 300),
      ];
      final words = [
        word('A<', 182, 310, h: 22),
        word('B<', 412, 310, h: 22),
        word('C<', 712, 310, h: 22),
        word('D<', 962, 310, h: 22),
        word('aluminium,', 170, 350),
        word('metallic', 270, 350),
        word('99', 350, 350),
        word('alu,', 170, 370),
        word('schwarz,', 400, 350),
        word('seidenmatt', 480, 350),
        word('302', 580, 350),
        word('50%', 640, 346, h: 24),
        word('+', 790, 346, h: 24),
        word('500/0', 810, 346, h: 24),
        word('schwarz,', 640, 378),
        word('302', 730, 378),
        word('grau,', 810, 378),
        word('378', 870, 378),
        word('silber,', 950, 350),
        word('metallic', 1020, 350),
        word('90', 1100, 350),
      ];
      final rows = flagTableRows(flags, words, 1700, 2400);
      expect([for (final r in rows) r.label], ['A', 'B', 'C', 'D']);
      expect(
        [for (final r in rows) r.code],
        ['99', '302', '302 + 378 (50/50)', '90'],
      );
      expect(rows.first.box.left, closeTo(170 / 1700, 1e-9));
    });

    test('shares beside the flag, coats, a code stuck to its word (07086)', () {
      final flags = [
        flag(220, 230, h: 40),
        flag(580, 230, h: 40),
        flag(1300, 230, h: 40),
      ];
      final words = [
        // A: 95 % [A< 5 %, then "schwarz, seidenmatt 302 + eisen, metallic 91".
        word('95', 110, 240),
        word('%', 135, 240),
        word('5', 300, 240),
        word('0/0', 315, 240),
        word('schwarz,', 110, 280),
        word('seidenmatt', 185, 280),
        word('302', 280, 280),
        word('+', 312, 282),
        word('eisen,', 330, 280),
        word('metallic', 390, 280),
        word('91', 470, 280),
        // B: one paint, its code stuck to the word.
        word('schwarz,', 580, 280),
        word('glänzend7', 660, 280),
        // D: 1. [D< 2.: two coats.
        word('l.', 1200, 240),
        word('2.', 1385, 240),
        word('aluminium,', 1200, 280),
        word('99', 1300, 280),
        word('rot,', 1385, 280),
        word('731', 1430, 280),
      ];
      final rows = flagTableRows(
        flags,
        words,
        1700,
        2400,
        letters: ['A', 'B', 'D'],
      );
      expect(
        [for (final r in rows) r.code],
        ['302 + 91 (95/5)', '7', '99 puis 731'],
      );
    });

    test('one share read of two is completed to 100 %', () {
      final flags = [flag(220, 230, h: 40)];
      final words = [
        word('95', 110, 240),
        word('%', 135, 240),
        word('schwarz,', 110, 280),
        word('302', 200, 280),
        word('eisen,', 300, 280),
        word('91', 360, 280),
      ];
      expect(
        flagTableRows(flags, words, 1700, 2400).single.code,
        '302 + 91 (95/5)',
      );
    });

    test('two codes without a share or coat read are left to Eric', () {
      final flags = [flag(220, 230, h: 40)];
      final words = [
        word('aluminium,', 220, 280),
        word('99', 320, 280),
        word('rot,', 380, 280),
        word('731', 420, 280),
      ];
      expect(flagTableRows(flags, words, 1700, 2400).single.code, '');
    });

    test('letters not read are guessed from their neighbours', () {
      final flags = [for (var i = 0; i < 5; i++) flag(100 + i * 200, 300)];
      List<String?> labels(List<String> letters) => [
        for (final r in flagTableRows(
          flags,
          const [],
          1700,
          2400,
          letters: letters,
        ))
          r.label,
      ];
      expect(labels(['A', '', 'C', '', '']), ['A', 'B', 'C', 'D', 'E']);
      // A letter may be missing from the alphabet (07086 has no K in its
      // second row): an unread one between L and N is not guessed as M
      // when it could be another.
      expect(labels(['', 'M', 'K', '', 'O']), ['L', 'M', 'K', '', 'O']);
      // Nothing read: A, B, C… to check.
      expect(labels(['', '', '', '', '']), ['A', 'B', 'C', 'D', 'E']);
    });

    test('letters read together are split over their cells', () {
      final scan = FlagScan(
        width: 1700,
        height: 2400,
        flags: const [],
        sheet: Uint8List(0),
        bands: const [],
        letterCells: [
          for (var i = 0; i < 4; i++) Rect.fromLTWH(i * 140.0, 1000, 140, 180),
        ],
      );
      expect(
        scan.lettersFrom([
          (text: 'AB', box: const Rect.fromLTWH(45, 1045, 190, 90)),
          (text: 'l', box: const Rect.fromLTWH(330, 1045, 30, 90)),
          (text: 'd', box: const Rect.fromLTWH(470, 1045, 50, 90)),
        ]),
        ['A', 'B', 'I', 'D'],
      );
    });

    test('letters read together go to the cells they cover most', () {
      // Read on the tablet (07242): the box of "IJ" starts after the "I",
      // which is narrow, and runs into the next cell.
      final scan = FlagScan(
        width: 1700,
        height: 2400,
        flags: const [],
        sheet: Uint8List(0),
        bands: const [],
        letterCells: const [
          Rect.fromLTRB(1153, 990, 1316, 1170),
          Rect.fromLTRB(1316, 990, 1436, 1170),
          Rect.fromLTRB(1436, 990, 1587, 1170),
          Rect.fromLTRB(1587, 990, 1758, 1170),
        ],
      );
      expect(
        scan.lettersFrom([
          (text: 'H', box: const Rect.fromLTWH(1255, 1026, 32, 108)),
          (text: 'IJ', box: const Rect.fromLTWH(1399, 1026, 213, 108)),
          (text: 'K', box: const Rect.fromLTWH(1687, 1026, 32, 108)),
        ]),
        ['H', 'I', 'J', 'K'],
      );
    });

    test('digits misread as signs, and a short code by its flag', () {
      final flags = [for (var i = 0; i < 4; i++) flag(100 + i * 300, 300)];
      final words = [
        // Just under the flag, nearly level with it: a code, not a coat.
        word('anthrazit,', 100, 340, h: 17),
        word('matt', 190, 340, h: 17),
        word('9', 235, 340, h: 17),
        word('schwarz,', 400, 345),
        word('\$02', 480, 345),
        word('silber,', 700, 345),
        word('9)', 770, 345),
        word('weiß,', 1000, 345),
        word('30t', 1060, 345),
      ];
      expect(
        [for (final r in flagTableRows(flags, words, 1700, 2400)) r.code],
        ['9', '302', '90', '301'],
      );
    });

    test('words on the sheet come back to the page', () {
      final scan = FlagScan(
        width: 1700,
        height: 2400,
        flags: const [],
        sheet: Uint8List(0),
        bands: const [
          (page: Rect.fromLTRB(0, 300, 1700, 400), top: 0, scale: 2),
          (page: Rect.fromLTRB(0, 700, 1700, 800), top: 224, scale: 2),
        ],
      );
      final words = scan.pageWords([
        (text: '99', box: const Rect.fromLTWH(200, 100, 40, 30)),
        (text: '31', box: const Rect.fromLTWH(200, 324, 40, 30)),
      ]);
      expect(words.first.box, const Rect.fromLTWH(100, 350, 20, 15));
      expect(words.last.box, const Rect.fromLTWH(100, 750, 20, 15));
    });
  });

  group('Revell profile', () {
    test('kit makers get their format, an unknown one none', () {
      expect(
        ColourCodeProfile.forManufacturer('Revell'),
        ColourCodeProfile.revell,
      );
      expect(
        ColourCodeProfile.forManufacturer('Platz'),
        ColourCodeProfile.platz,
      );
      expect(ColourCodeProfile.forManufacturer('Hasegawa'), isNull);
    });

    test('an unknown maker takes the format its table was read with', () {
      expect(
        ColourCodeProfile.forKit('Hasegawa', [(code: '99', label: 'A')]),
        ColourCodeProfile.revell,
      );
      expect(
        ColourCodeProfile.forKit('Hasegawa', [(code: 'XF-1', label: 'XF-1')]),
        ColourCodeProfile.tamiya,
      );
      expect(
        ColourCodeProfile.forKit('Hasegawa', const []),
        ColourCodeProfile.platz,
      );
    });

    test('mix and coats codes', () {
      expect(mixCode([302, 378], [50, 50]), '302 + 378 (50/50)');
      expect(isMixCode('302 + 378 (50/50)'), isTrue);
      expect(coatsCode([99, 731]), '99 puis 731');
      expect(isCoatsCode('99 puis 731'), isTrue);
      expect(isMixCode('99'), isFalse);
    });
  });
}
