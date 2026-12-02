/// Helpers to search paints by code or name, forgiving about case, accents
/// and separators ("xf62" finds "XF-62", "70950" finds "70.950").
library;

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'î': 'i', 'ï': 'i', 'í': 'i', //
  'ô': 'o', 'ö': 'o', 'ó': 'o', //
  'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u', //
  'ç': 'c', 'ñ': 'n',
};

final _separators = RegExp(r'[\s.\-_/]');

/// Lower case, without accents nor separators.
String searchKey(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString().replaceAll(_separators, '');
}

/// True when every word of [query] is found in one of [fields].
/// An empty query matches everything.
bool matchesSearch(String query, Iterable<String> fields) {
  final words = query.trim().split(RegExp(r'\s+')).map(searchKey);
  final haystack = fields.map(searchKey).join('|');
  return words.every(haystack.contains);
}

final _chunks = RegExp(r'\d+|\D+');

/// Orders codes the way a person would: "XF-2" before "XF-10".
int naturalCompare(String a, String b) {
  final chunksA = _chunks.allMatches(a.toLowerCase()).map((m) => m[0]!);
  final chunksB = _chunks.allMatches(b.toLowerCase()).map((m) => m[0]!);
  final itA = chunksA.iterator;
  final itB = chunksB.iterator;
  while (true) {
    final hasA = itA.moveNext();
    final hasB = itB.moveNext();
    if (!hasA || !hasB) return (hasA ? 1 : 0) - (hasB ? 1 : 0);
    final numA = int.tryParse(itA.current);
    final numB = int.tryParse(itB.current);
    final result = numA != null && numB != null
        ? numA.compareTo(numB)
        : itA.current.compareTo(itB.current);
    if (result != 0) return result;
  }
}
