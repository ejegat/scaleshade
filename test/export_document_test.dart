import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:scaleshade/core/export/export_document.dart';

void main() {
  const doc = ExportDocument(
    title: 'Schémas · Audi R8',
    subtitle: 'ScaleShade · 08/12/2026',
    sections: [
      ExportSection(
        heading: 'Comparaison',
        blocks: [
          ExportParagraph('Une ligne par pastille.'),
          ExportTable(
            headers: ['Pastille', 'Original', 'Variante 1'],
            rows: [
              ['1', 'XF-1', 'X-1'],
              ['2', 'XF-64 | manque'],
            ],
          ),
        ],
      ),
      ExportSection(
        heading: 'À faire',
        blocks: [
          ExportItem(strong: 'Vernis', notes: ['2 couches']),
          ExportItem(strong: 'Mastic', checkbox: false),
          ExportParagraph('Fin.'),
        ],
      ),
    ],
    footer: 'Teintes indicatives.',
  );

  test('a document in Markdown: tables, items, paragraphs', () {
    expect(
      exportMarkdown(doc),
      '# Schémas · Audi R8\n'
      '\n'
      'ScaleShade · 08/12/2026\n'
      '\n'
      '## Comparaison\n'
      '\n'
      'Une ligne par pastille.\n'
      '\n'
      '| Pastille | Original | Variante 1 |\n'
      '| --- | --- | --- |\n'
      '| 1 | XF-1 | X-1 |\n'
      r'| 2 | XF-64 \| manque |  |'
      '\n'
      '\n'
      '## À faire\n'
      '\n'
      '- [ ] **Vernis**\n'
      '  - 2 couches\n'
      '- **Mastic**\n'
      '\n'
      'Fin.\n'
      '\n'
      '_Teintes indicatives._\n',
    );
  });

  test('a document as a PDF', () async {
    pw.Font font(String name) => pw.Font.ttf(
      File('assets/fonts/$name.ttf').readAsBytesSync().buffer.asByteData(),
    );
    final pdf = await exportPdf(
      doc,
      regular: font('Inter-400'),
      bold: font('Inter-600'),
    );
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });
}
