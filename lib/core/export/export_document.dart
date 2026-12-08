/// Generic export (brick 8.4): a document made of sections, check-box
/// items and tables, written as Markdown or as a PDF the size of a phone
/// screen, then shared through the Android menu. The shopping list uses it;
/// the scheme comparison (9c) will give it a table.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'markdown.dart';
import 'share_file.dart';

/// A document to export.
class ExportDocument {
  const ExportDocument({
    required this.title,
    this.subtitle,
    required this.sections,
    this.footer,
  });

  final String title;

  /// Under the title: "ScaleShade · 08/12/2026 · 15 articles".
  final String? subtitle;
  final List<ExportSection> sections;

  /// A last line in small print.
  final String? footer;
}

/// A titled part of the document.
class ExportSection {
  const ExportSection({required this.heading, required this.blocks});

  final String heading;
  final List<ExportBlock> blocks;
}

/// What a section holds.
sealed class ExportBlock {
  const ExportBlock();
}

/// A line to tick: [strong] in bold, then [text]; [notes] in small print
/// under it. [color] draws a colour chip before it in the PDF (ARGB).
class ExportItem extends ExportBlock {
  const ExportItem({
    required this.strong,
    this.text = '',
    this.notes = const [],
    this.color,
    this.checkbox = true,
  });

  final String strong;
  final String text;
  final List<String> notes;
  final int? color;
  final bool checkbox;
}

/// A table: one header row, then [rows] (a short row gets empty cells).
class ExportTable extends ExportBlock {
  const ExportTable({required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;
}

/// A plain paragraph.
class ExportParagraph extends ExportBlock {
  const ExportParagraph(this.text);

  final String text;
}

/// The two formats offered.
enum ExportFormat {
  pdf('PDF', 'Se lit partout sur le téléphone', 'pdf', 'application/pdf'),
  markdown(
    'Markdown',
    'Texte simple, pour une appli de notes',
    'md',
    'text/markdown',
  );

  const ExportFormat(this.label, this.hint, this.extension, this.mimeType);

  final String label;
  final String hint;
  final String extension;
  final String mimeType;
}

/// The document in Markdown: "#" title, "##" sections, "- [ ]" items with
/// their notes as sub-items, tables as Markdown tables.
String exportMarkdown(ExportDocument doc) {
  String item(ExportItem i) => [
    '- ${i.checkbox ? '[ ] ' : ''}**${mdEscape(i.strong)}**'
        '${i.text.isEmpty ? '' : ' ${mdEscape(i.text)}'}',
    for (final note in i.notes) '  - ${mdEscape(note)}',
  ].join('\n');

  final parts = <String>[
    '# ${mdEscape(doc.title)}',
    if (doc.subtitle case final subtitle?) mdEscape(subtitle),
  ];
  for (final section in doc.sections) {
    parts.add('## ${mdEscape(section.heading)}');
    // Items one under the other; a table or a paragraph apart.
    final items = <String>[];
    void flush() {
      if (items.isNotEmpty) parts.add(items.join('\n'));
      items.clear();
    }

    for (final block in section.blocks) {
      switch (block) {
        case ExportItem():
          items.add(item(block));
        case ExportTable():
          flush();
          parts.add(markdownTable(block.headers, block.rows));
        case ExportParagraph():
          flush();
          parts.add(mdEscape(block.text));
      }
    }
    flush();
  }
  if (doc.footer case final footer?) parts.add('_${mdEscape(footer)}_');
  return '${parts.join('\n\n')}\n';
}

/// The document as a PDF of phone-screen pages (390 × 844 points), in the
/// app's Inter font ([regular], [bold]) for accents and apostrophes.
Future<Uint8List> exportPdf(
  ExportDocument doc, {
  required pw.Font regular,
  required pw.Font bold,
}) {
  const grey = PdfColor.fromInt(0xFF5F6368);
  const rule = PdfColor.fromInt(0xFFE3DED6);

  pw.Widget box({PdfColor? fill, PdfColor border = PdfColors.black}) =>
      pw.Container(
        width: 14,
        height: 14,
        margin: const pw.EdgeInsets.only(top: 1, right: 10),
        decoration: pw.BoxDecoration(
          color: fill,
          border: pw.Border.all(color: border, width: fill == null ? 1.2 : 0.5),
          borderRadius: pw.BorderRadius.circular(2),
        ),
      );

  pw.Widget item(ExportItem i) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 8),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.5)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (i.checkbox) box(),
        if (i.color case final color?)
          box(fill: PdfColor.fromInt(color), border: rule),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                      text: i.strong,
                      style: pw.TextStyle(font: bold, fontSize: 13),
                    ),
                    if (i.text.isNotEmpty)
                      pw.TextSpan(
                        text: '  ${i.text}',
                        style: const pw.TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
              for (final note in i.notes)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 3),
                  child: pw.Text(
                    note,
                    style: const pw.TextStyle(fontSize: 10, color: grey),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  pw.Widget table(ExportTable t) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 6),
    child: pw.TableHelper.fromTextArray(
      headers: t.headers,
      data: [
        for (final row in t.rows)
          [
            for (var c = 0; c < t.headers.length; c++)
              c < row.length ? row[c] : '',
          ],
      ],
      headerStyle: pw.TextStyle(font: bold, fontSize: 10),
      cellStyle: const pw.TextStyle(fontSize: 10),
      headerDecoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(width: 0.8)),
      ),
      border: null,
      rowDecoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.5)),
      ),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    ),
  );

  final pdf = pw.Document(title: doc.title, creator: 'ScaleShade');
  pdf.addPage(
    pw.MultiPage(
      pageFormat: const PdfPageFormat(390, 844, marginAll: 24),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      build: (_) => [
        pw.Text(doc.title, style: pw.TextStyle(font: bold, fontSize: 22)),
        if (doc.subtitle case final subtitle?) ...[
          pw.SizedBox(height: 2),
          pw.Text(
            subtitle,
            style: const pw.TextStyle(fontSize: 11, color: grey),
          ),
        ],
        for (final section in doc.sections) ...[
          pw.SizedBox(height: 16),
          pw.Text(
            section.heading.toUpperCase(),
            style: pw.TextStyle(
              font: bold,
              fontSize: 11,
              color: grey,
              letterSpacing: 1,
            ),
          ),
          for (final block in section.blocks)
            switch (block) {
              ExportItem() => item(block),
              ExportTable() => table(block),
              ExportParagraph() => pw.Padding(
                padding: const pw.EdgeInsets.only(top: 6),
                child: pw.Text(
                  block.text,
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
            },
        ],
        if (doc.footer case final footer?) ...[
          pw.SizedBox(height: 16),
          pw.Text(footer, style: const pw.TextStyle(fontSize: 10, color: grey)),
        ],
      ],
    ),
  );
  return pdf.save();
}

/// The file's bytes in [format].
Future<Uint8List> exportBytes(ExportDocument doc, ExportFormat format) async {
  switch (format) {
    case ExportFormat.markdown:
      return Uint8List.fromList(utf8.encode(exportMarkdown(doc)));
    case ExportFormat.pdf:
      Future<pw.Font> font(String name) async =>
          pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
      return exportPdf(
        doc,
        regular: await font('Inter-400'),
        bold: await font('Inter-600'),
      );
  }
}

/// Writes the document in [format] as "[fileBase]-2026-12-08.pdf" and opens
/// the Android share menu.
Future<void> shareDocument(
  ExportDocument doc,
  ExportFormat format, {
  required String fileBase,
  DateTime? date,
}) async {
  final day = (date ?? DateTime.now()).toIso8601String().substring(0, 10);
  await shareFile(
    fileName: '$fileBase-$day.${format.extension}',
    bytes: await exportBytes(doc, format),
    mimeType: format.mimeType,
    subject: doc.title,
  );
}
