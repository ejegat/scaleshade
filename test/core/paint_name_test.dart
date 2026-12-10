import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/utils/paint_name.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';

CatalogEntry _entry(String brand, String range, String code, String name) =>
    CatalogEntry(
      paint: Paint(
        id: 1,
        brandId: 1,
        range: range,
        code: code,
        name: name,
        color: 0xFF000000,
      ),
      brand: Brand(id: 1, name: brand),
    );

void main() {
  test('a name that repeats the code is not shown again', () {
    expect(nameRepeatsCode('Nuln Oil', 'Nuln Oil'), isTrue);
    // A swatch code is typed in capitals.
    expect(nameRepeatsCode('NULN OIL', 'Nuln Oil'), isTrue);
    expect(nameRepeatsCode('XF-1', 'Flat Black'), isFalse);
    expect(paintNameAfterCode('Nuln Oil', 'Nuln Oil'), '');
    expect(paintNameAfterCode('XF-1', 'Flat Black'), 'Flat Black');
    expect(joinShown(['Citadel Nuln Oil', ''], ' · '), 'Citadel Nuln Oil');
  });

  test('a catalogue entry shows its name once', () {
    final citadel = _entry('Citadel', 'Shade', 'Nuln Oil', 'Nuln Oil');
    expect(citadel.label, 'Citadel Nuln Oil');
    expect(citadel.shownName, '');
    expect(citadel.labelWithName, 'Citadel Nuln Oil');
    final tamiya = _entry('Tamiya', 'Acrylic Mini', 'XF-1', 'Flat Black');
    expect(tamiya.labelWithName, 'Tamiya XF-1 Flat Black');
    expect(tamiya.shownName, 'Flat Black');
  });
}
