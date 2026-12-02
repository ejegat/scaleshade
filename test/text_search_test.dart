import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/utils/text_search.dart';

void main() {
  test('search ignores case, accents and separators', () {
    expect(matchesSearch('xf62', ['XF-62', 'Olive Drab']), isTrue);
    expect(matchesSearch('70950', ['70.950', 'Black']), isTrue);
    expect(matchesSearch('olive', ['XF-62', 'Olive Drab']), isTrue);
    expect(matchesSearch('vert armee', ['Vert armée']), isTrue);
    expect(matchesSearch('tamiya olive', ['Tamiya', 'Olive Drab']), isTrue);
    expect(matchesSearch('grey', ['XF-62', 'Olive Drab']), isFalse);
    expect(matchesSearch('  ', ['anything']), isTrue);
  });

  test('codes are sorted as a person would', () {
    final codes = ['XF-10', 'XF-2', 'X-1', 'XF-1', '155', '33'];
    codes.sort(naturalCompare);
    expect(codes, ['33', '155', 'X-1', 'XF-1', 'XF-2', 'XF-10']);
  });
}
