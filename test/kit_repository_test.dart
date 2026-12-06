import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/starter_catalog.dart';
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
    'kits are listed in progress first, then in preparation, stash, finished',
    () async {
      await add('Stash', reference: '1');
      await add('Done', reference: '2', status: KitStatus.finished);
      await add('Bench', reference: '3', status: KitStatus.inProgress);
      await add('Prep', reference: '4', status: KitStatus.preparing);

      final kits = await repo.watchKits().first;
      expect(kits.map((k) => k.name), ['Bench', 'Prep', 'Stash', 'Done']);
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

  test('duplicates match the reference loosely, whatever the brand', () async {
    await add('Spitfire', reference: '61119');
    await add('Other brand', manufacturer: 'Airfix', reference: '61119');
    final kits = await repo.watchKits().first;

    expect(findDuplicates(kits, reference: '61 119'), hasLength(2));
    expect(findDuplicates(kits, reference: ''), isEmpty);
    final self = kits.firstWhere((k) => k.name == 'Spitfire');
    expect(
      findDuplicates(kits, reference: '61119', exceptId: self.id),
      hasLength(1),
    );
  });

  test('duplicate message names where the copies are', () async {
    await add('A');
    var kits = await repo.watchKits().first;
    expect(
      duplicateMessage(kits, manufacturer: 'tamiya'),
      'Cette référence est déjà dans votre stock de boîtes (1 exemplaire).',
    );
    expect(
      duplicateMessage(kits, manufacturer: 'Revell'),
      'Cette référence existe déjà chez Tamiya (A). Vérifiez la marque.',
    );

    await add('B', status: KitStatus.inProgress);
    kits = await repo.watchKits().first;
    expect(
      duplicateMessage(kits, manufacturer: ''),
      'Vous avez déjà cette maquette : 1 dans le stock de boîtes, 1 en cours.',
    );

    await add('C', status: KitStatus.preparing);
    kits = await repo.watchKits().first;
    expect(
      duplicateMessage(kits, manufacturer: ''),
      'Vous avez déjà cette maquette : 1 dans le stock de boîtes, '
      '1 en préparation, 1 en cours.',
    );
  });

  test('kit brands start with a list and ignore case when added', () async {
    final names = (await repo.watchKitBrands().first).map((b) => b.name);
    expect(names, containsAll(['Airfix', 'Revell', 'Tamiya']));
    expect(await repo.addKitBrand('airfix'), 'Airfix');
    expect(await repo.addKitBrand(' Kinetic '), 'Kinetic');
  });

  test('renaming a kit brand renames its kits; deleting clears them', () async {
    await add('Spitfire', manufacturer: 'Tamiya');
    var brands = await repo.watchKitBrands().first;
    final tamiya = brands.firstWhere((b) => b.name == 'Tamiya');

    expect(
      () => repo.renameKitBrand(tamiya, 'revell'),
      throwsA(isA<DuplicateKitBrandException>()),
    );
    await repo.renameKitBrand(tamiya, 'Tamiya Japan');
    expect((await repo.watchKits().first).single.manufacturer, 'Tamiya Japan');

    brands = await repo.watchKitBrands().first;
    final renamed = brands.firstWhere((b) => b.name == 'Tamiya Japan');
    await repo.deleteKitBrand(renamed);
    expect((await repo.watchKits().first).single.manufacturer, '');
    final left = (await repo.watchKitBrands().first).map((b) => b.name);
    expect(left, isNot(contains('Tamiya Japan')));
  });

  test('seeding kit brands adds manufacturers typed on kits', () async {
    await add('Kit', manufacturer: 'Zoukei-Mura');
    await seedKitBrands(db);
    final names = (await repo.watchKitBrands().first).map((b) => b.name);
    expect(names, contains('Zoukei-Mura'));
  });
}
