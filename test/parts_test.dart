import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

void main() {
  late AppDatabase db;
  late PartsRepository repo;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = PartsRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24001',
      scale: '1/24',
      status: KitStatus.preparing,
    );
  });
  tearDown(() => db.close());

  Future<List<String>> names() async => [
    for (final p in await repo.watchParts(kitId).first) p.reference,
  ];

  /// A colour placed on [part] at a first step.
  Future<void> placeOn(String part) async {
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1 + (await db.select(db.manualPages).get()).length,
            imagePath: 'p.jpg',
          ),
        );
    await StepRepository(db)
        .addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
    final step = (await db.select(db.buildSteps).get()).last;
    final swatch = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: 'XF-1');
    await PlacementRepository(db).addPlacement(
      kitId: kitId,
      stepId: step.id,
      pageId: pageId,
      swatchId: swatch,
      partReference: part,
      x: 0.5,
      y: 0.5,
    );
  }

  test('names: letter sprue, named sprue, plain numbers', () {
    String name(String? sprue, PartNumbering numbering) =>
        partLabel(sprueName: sprue, number: 28, numbering: numbering);
    expect(name('B', PartNumbering.bySprue), 'B28');
    expect(name('Carrosserie', PartNumbering.bySprue), 'Carrosserie 28');
    expect(name(null, PartNumbering.bySprue), '28');
    expect(name('B', PartNumbering.plain), '28');
    expect(normalizePartReference(' b 12 '), 'B12');
    expect(sprueOf('PE3'), 'PE');
    expect(normalizeSprueName(' pe '), 'PE');
    expect(normalizeSprueName('carrosserie  avant'), 'carrosserie avant');
    expect(sprueTitle('B'), 'Grappe B');
    expect(sprueTitle('Carrosserie'), 'Carrosserie');
  });

  test('declaring 4 sprues of 30 creates their 120 parts', () async {
    for (final letter in ['A', 'B', 'C', 'D']) {
      await repo.addSprue(kitId, letter, 30, copies: letter == 'D' ? 2 : 1);
    }
    final sprues = await repo.watchSprues(kitId).first;
    expect(sprues.map((s) => s.name), ['A', 'B', 'C', 'D']);
    expect(nextSprueLetter(sprues), 'E');
    expect(sprues.last.copies, 2);
    final all = await names();
    expect(all, hasLength(120));
    expect(all.take(3), ['A1', 'A2', 'A3']);
    expect(all.last, 'D30');
    expect(
      () => repo.addSprue(kitId, 'a', 3),
      throwsA(isA<DuplicateSprueException>()),
    );
  });

  test('a sprue changed: fewer parts, renamed, deleted', () async {
    await repo.addSprue(kitId, 'B', 5);
    await placeOn('B5');
    var sprue = (await repo.watchSprues(kitId).first).single;

    // Fewer parts: B4 goes, B5 stays since a colour is placed on it.
    await repo.updateSprue(sprue, 'B', 3);
    expect(await names(), ['B1', 'B2', 'B3', 'B5']);

    // A name instead of a letter: its parts follow.
    sprue = (await repo.watchSprues(kitId).first).single;
    await repo.updateSprue(sprue, 'Caisse', 3);
    expect(await names(), ['Caisse 1', 'Caisse 2', 'Caisse 3', 'Caisse 5']);

    // Deleting the sprue deletes its parts and the colour placed.
    expect(await repo.placementCountOnSprue(sprue.id), 1);
    await repo.deleteSprue(sprue);
    expect(await names(), isEmpty);
    expect(await db.select(db.placements).get(), isEmpty);
  });

  test('plain numbers: 1 to N, then fewer; numbering switched', () async {
    await repo.setNumbering(kitId, PartNumbering.plain);
    await repo.setPlainCount(kitId, 94);
    expect((await names()).length, 94);
    await placeOn('94');
    await repo.setPlainCount(kitId, 90);
    final left = await names();
    expect(left.length, 91);
    expect(left.last, '94');

    // A sprue in plain numbering creates no part; per sprue it does.
    await repo.addSprue(kitId, 'B', 2);
    expect((await names()).length, 91);
    await repo.setNumbering(kitId, PartNumbering.bySprue);
    expect(await names(), containsAll(['B1', 'B2', '1', '94']));
    // Back to plain: B1 and 1 would clash, B1 keeps its sprue name.
    await repo.setNumbering(kitId, PartNumbering.plain);
    final back = await names();
    expect(back, containsAll(['B1', 'B2', '1']));
    expect(back.toSet(), hasLength(back.length));
  });

  test('a part added, marked unused, removed with its colour', () async {
    final b = await repo.addSprue(kitId, 'B', 2);
    final id = await repo.addPart(kitId, sprueId: b, number: 95);
    expect(
      () => repo.addPart(kitId, sprueId: b, number: 95),
      throwsA(isA<DuplicatePartException>()),
    );
    await repo.setUnused(id, true);
    final part = (await repo.watchParts(kitId).first).last;
    expect((part.reference, part.isUnused), ('B95', true));

    await placeOn('B95');
    expect(await repo.placementCount([id]), 1);
    await repo.deletePart(id);
    expect(await db.select(db.placements).get(), isEmpty);
    expect(await names(), ['B1', 'B2']);
  });

  test('a placed part not declared is added to its sprue', () async {
    await repo.addSprue(kitId, 'B', 2);
    expect(await repo.ensurePart(kitId, 'b2'), isNonZero);
    expect(await names(), ['B1', 'B2']);
    await repo.ensurePart(kitId, 'C4');
    final sprues = await repo.watchSprues(kitId).first;
    expect(sprues.map((s) => (s.name, s.partCount)), [('B', 2), ('C', 0)]);
    expect(await names(), ['B1', 'B2', 'C4']);
    // A named sprue: the number typed is its part.
    await repo.ensurePart(kitId, '3', sprueName: 'Roues');
    expect(await names(), contains('Roues 3'));
  });

  test('a part of a plain-numbered kit is found by its number', () async {
    await repo.setNumbering(kitId, PartNumbering.plain);
    await repo.setPlainCount(kitId, 20);
    final id = (await repo.watchParts(kitId).first)
        .firstWhere((p) => p.reference == '13')
        .id;
    // "B13" typed: the declared 13, no sprue created.
    expect(await repo.ensurePart(kitId, 'B13'), id);
    expect(await repo.ensurePart(kitId, '13'), id);
    expect(await repo.watchSprues(kitId).first, isEmpty);
  });
}
