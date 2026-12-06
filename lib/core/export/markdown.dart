/// Small Markdown writer shared by the exports (shopping list in brick 8,
/// scheme comparison in brick 9c): a table in, Markdown text out. Sharing
/// the file is `shareFile` (share_file.dart).
library;

/// [text] with the characters Markdown would read as formatting escaped,
/// on one line.
String mdEscape(String text) => text
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAllMapped(RegExp(r'([\\`*_\[\]#|<>~])'), (m) => '\\${m[1]}')
    .trim();

/// A Markdown table: one header row, then [rows]. Cells are escaped; a
/// short row is padded with empty cells.
String markdownTable(List<String> headers, List<List<String>> rows) {
  String line(List<String> cells) => [
    for (var i = 0; i < headers.length; i++)
      ' ${i < cells.length ? mdEscape(cells[i]) : ''} ',
  ].join('|');
  return [
    '|${line(headers)}|',
    '|${List.filled(headers.length, ' --- ').join('|')}|',
    for (final row in rows) '|${line(row)}|',
  ].join('\n');
}
