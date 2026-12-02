import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';

void main() {
  late AppDatabase db;
  late KitRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = KitRepository(db);
  });
  tearDown(() => db.close());

  Future<int> add(
    String name, {
    String manufacturer = 'Tamiya',
    String reference = '61119',
    KitStatus status = KitStatus.notStarted,
  }) => repo.addKit(
    name: name,
    manufacturer: manufacturer,
    reference: reference,
    scale: '1/48',
    status: status,
  );

  test(
    'kits are listed in progress first, then stash, then finished',
    () async {
      await add('Stash', reference: '1');
      await add('Done', reference: '2', status: KitStatus.finished);
      await add('Bench', reference: '3', status: KitStatus.inProgress);

      final kits = await repo.watchKits().first;
      expect(kits.map((k) => k.name), ['Bench', 'Stash', 'Done']);
    },
  );

  test('a kit can be updated and deleted', () async {
    final id = await add(' Spitfire ');
    await repo.updateKit(
      id,
      name: 'Spitfire Mk.I',
      manufacturer: 'Tamiya',
      reference: '61119',
      scale: '1/48',
      status: KitStatus.inProgress,
      photoPath: 'kit_photos/1.jpg',
    );
    final kit = (await repo.watchKits().first).single;
    expect(kit.name, 'Spitfire Mk.I');
    expect(kit.status, KitStatus.inProgress);
    expect(kit.photoPath, 'kit_photos/1.jpg');

    await repo.deleteKit(id);
    expect(await repo.watchKits().first, isEmpty);
  });

  test('duplicates match the reference loosely and the same brand', () async {
    await add('Spitfire', reference: '61119');
    await add('Other brand', manufacturer: 'Airfix', reference: '61119');
    final kits = await repo.watchKits().first;

    final sameBrand = findDuplicates(
      kits,
      manufacturer: 'tamiya',
      reference: '61 119',
    );
    expect(sameBrand.map((k) => k.name), ['Spitfire']);

    final unknownBrand = findDuplicates(
      kits,
      manufacturer: '',
      reference: '61119',
    );
    expect(unknownBrand, hasLength(2));

    expect(
      findDuplicates(kits, manufacturer: 'Tamiya', reference: ''),
      isEmpty,
    );
    final self = kits.firstWhere((k) => k.name == 'Spitfire');
    expect(
      findDuplicates(
        kits,
        manufacturer: 'Tamiya',
        reference: '61119',
        exceptId: self.id,
      ),
      isEmpty,
    );
  });

  test('duplicate message names where the copies are', () async {
    await add('A');
    var kits = await repo.watchKits().first;
    expect(
      duplicateMessage(kits),
      'Cette référence est déjà dans votre stock de boîtes (1 exemplaire).',
    );

    await add('B', status: KitStatus.inProgress);
    kits = await repo.watchKits().first;
    expect(
      duplicateMessage(kits),
      'Vous avez déjà cette maquette : 1 dans le stock de boîtes, 1 en cours.',
    );
  });
}
