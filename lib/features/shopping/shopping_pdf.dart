import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/plural.dart';
import 'shopping_list.dart';

/// The list sent to the phone as a PDF (screen 12): a page the size of a
/// phone screen, a check box per line, by brand, with the equivalents to
/// look for when the shop does not have the paint. [regular] and [bold]
/// are the app's Inter font (accents and typographic apostrophes).
Future<Uint8List> shoppingPdf({
  required List<BrandLines> groups,
  required List<Alternative> Function(ShoppingLine) alternatives,
  required DateTime date,
  required pw.Font regular,
  required pw.Font bold,
}) {
  const grey = PdfColor.fromInt(0xFF5F6368);
  const line = PdfColor.fromInt(0xFFE3DED6);
  final pots = [
    for (final g in groups)
      for (final l in g.lines) l.item.potCount,
  ].fold(0, (a, b) => a + b);

  pw.Widget paintRow(ShoppingLine l) {
    final paint = l.entry.paint;
    final instead = alternatives(l);
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: line, width: 0.5)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 14,
            height: 14,
            margin: const pw.EdgeInsets.only(top: 1, right: 10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(width: 1.2),
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.Container(
            width: 14,
            height: 14,
            margin: const pw.EdgeInsets.only(top: 1, right: 10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(paint.color),
              border: pw.Border.all(color: line, width: 0.5),
              borderRadius: pw.BorderRadius.circular(3),
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.RichText(
                  text: pw.TextSpan(
                    children: [
                      pw.TextSpan(
                        text: paint.code,
                        style: pw.TextStyle(font: bold, fontSize: 13),
                      ),
                      pw.TextSpan(
                        text:
                            '  ${paint.name} · '
                            '${plural(l.item.potCount, 'pot')}',
                        style: const pw.TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (instead.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 3),
                    child: pw.Text(
                      'Si introuvable : ${[for (final a in instead) '${a.entry.label} (${alternativeLabel(a)})'].join(', ')}',
                      style: const pw.TextStyle(fontSize: 10, color: grey),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  final doc = pw.Document(title: 'Liste d’achats', creator: 'ScaleShade');
  doc.addPage(
    pw.MultiPage(
      pageFormat: const PdfPageFormat(390, 844, marginAll: 24),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      build: (_) => [
        pw.Text(
          'Liste d’achats',
          style: pw.TextStyle(font: bold, fontSize: 22),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          'ScaleShade · ${frenchDate(date)} · ${plural(pots, 'pot')}',
          style: const pw.TextStyle(fontSize: 11, color: grey),
        ),
        for (final g in groups) ...[
          pw.SizedBox(height: 16),
          pw.Text(
            g.brand.name.toUpperCase(),
            style: pw.TextStyle(
              font: bold,
              fontSize: 11,
              color: grey,
              letterSpacing: 1,
            ),
          ),
          for (final l in g.lines) paintRow(l),
        ],
        pw.SizedBox(height: 16),
        pw.Text(
          'Équivalents indicatifs : vérifiez la teinte en rayon.',
          style: const pw.TextStyle(fontSize: 10, color: grey),
        ),
      ],
    ),
  );
  return doc.save();
}
