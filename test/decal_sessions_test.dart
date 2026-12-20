import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/decal_sessions.dart';

import 'support/schema_undo.dart';

/// Brick 10c-2: decal sessions, and colours added for a decal painted
/// instead.
void main() {
  late AppDatabase db;
  late DecalRepository decals;
  late int kitId;
  late List<int> pages;
  late List<int> steps;
  late StepWithZones marking;
  late int boxSheet;

  const box = (left: 0.4, top: 0.4, width: 0.04, height: 0.03);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    decals = DecalRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Spitfire',
      manufacturer: 'Tamiya',
      reference: '61119',
      scale: '1/48',
      status: KitStatus.inProgress,
    );
    pages = [
      for (var n = 1; n <= 5; n++)
        await db
            .into(db.manualPages)
            .insert(
              ManualPagesCompanion.insert(
                kitId: kitId,
                pageNumber: n,
                imagePath: 'missing$n.jpg',
                imageWidth: const Value(1000),
                imageHeight: const Value(1400),
              ),
            ),
    ];
    for (final page in pages.take(4)) {
      await StepRepository(db).addStep(kitId, page, wholePage);
    }
    await MarkingRepository(db).setPageMarking(kitId, pages[4]);
    steps = [
      for (final s in await StepRepository(db).watchSteps(kitId).first)
        s.step.id,
    ];
    marking = (await MarkingRepository(
      db,
    ).watchMarkingSteps(kitId).first).single;
    boxSheet = await decals.boxSheetOf(kitId);
  });
  tearDown(() => db.close());

  Future<int> lay(String number, int step, {int? page, int? linkTo}) =>
      decals.placeDecal(
        kitId: kitId,
        stepId: step,
        pageId: page ?? pages[steps.indexOf(step)],
        sheetId: boxSheet,
        number: number,
        box: box,
        linkedPlacementId: linkTo,
      );

  Future<List<DecalSession>> sessions({required bool group}) async =>
      decalSessions(
        ordered: steps,
        markings: [marking],
        decals: await decals.watchPlacedDecals(kitId).first,
        scheme: null,
        group: group,
      );

  String titles(List<DecalSession> list) =>
      list.map((s) => s.title((id) => steps.indexOf(id) + 1)).join(' | ');

  test('one session per step with decals; grouped, the steps that follow '
      'each other make one, with the final marking', () async {
    // Steps 1, 2 and 4 carry decals, and the final marking too.
    final atOne = await lay('1', steps[0]);
    await lay('2', steps[1]);
    await lay('3', steps[3]);
    await lay('9', marking.step.id, page: pages[4]);
    // Linked to step 1: laid with it, never counted twice.
    await lay('1', marking.step.id, page: pages[4], linkTo: atOne);

    var list = await sessions(group: false);
    expect(titles(list), 'Étape 1 | Étape 2 | Étape 4 | Marquage final');
    expect([for (final s in list) s.total], [1, 1, 1, 1]);

    list = await sessions(group: true);
    expect(titles(list), 'Étapes 1 et 2 | Marquage final, avec l’étape 4');
    expect([for (final s in list) s.total], [2, 2]);
    expect(list.last.contains(marking.step.id), isTrue);
    expect(list.last.contains(steps[3]), isTrue);

    // Turned off again: one session per step, states kept.
    await decals.setApplied(atOne, true);
    list = await sessions(group: false);
    expect(titles(list), 'Étape 1 | Étape 2 | Étape 4 | Marquage final');
    expect(list.first.finished, isTrue);
  });

  test('the grouping option is stored on the kit', () async {
    await KitRepository(db).setGroupDecalSessions(kitId, true);
    var kit = await (db.select(
      db.kits,
    )..where((k) => k.id.equals(kitId))).getSingle();
    expect(kit.groupDecalSessions, isTrue);
    await KitRepository(db).setGroupDecalSessions(kitId, false);
    kit = await (db.select(
      db.kits,
    )..where((k) => k.id.equals(kitId))).getSingle();
    expect(kit.groupDecalSessions, isFalse);
  });

  Future<List<int>> swatchIds() async => [
    for (final s in await db.select(db.paletteSwatches).get()) s.id,
  ];

  test('a colour added for a decal goes when no longer used; one of the '
      'palette stays', () async {
    final palette = PaletteRepository(db);
    final own = await palette.addSwatch(kitId: kitId, manualCode: 'XF-1');
    final added = await palette.addSwatch(
      kitId: kitId,
      manualCode: 'XF-2',
      addedForDecal: true,
    );
    final id = await lay('21', steps[0]);
    await decals.setDamaged(
      id,
      outcome: DecalDamageOutcome.painted,
      swatchIds: [own, added],
    );
    // Saved again unchanged: the colour added is kept.
    await decals.setDamaged(
      id,
      outcome: DecalDamageOutcome.painted,
      swatchIds: [own, added],
    );
    expect(await swatchIds(), unorderedEquals([own, added]));
    final placed = (await decals.watchPlacedDecals(kitId).first).single;
    expect(placed.swatchIds, unorderedEquals([own, added]));

    // Replaced instead: the colour added leaves the palette.
    await decals.setDamaged(
      id,
      outcome: DecalDamageOutcome.replaced,
      replacementSheetId: boxSheet,
      replacementNumber: '22',
    );
    expect(await swatchIds(), [own]);
  });

  test('a colour added for a decal and used elsewhere stays', () async {
    final added = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: 'XF-2', addedForDecal: true);
    final id = await lay('21', steps[0]);
    await decals.setDamaged(
      id,
      outcome: DecalDamageOutcome.painted,
      swatchIds: [added],
    );
    await PlacementRepository(db).addColourMark(
      stepId: steps[1],
      pageId: pages[1],
      swatchId: added,
      left: 0.1,
      top: 0.1,
      width: 0.05,
      height: 0.05,
    );
    await decals.setApplied(id, false);
    expect(await swatchIds(), [added]);
  });

  test('32 → 33: swatches are not added for a decal', () async {
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var fileDb = AppDatabase(NativeDatabase(file));
    final kit = await KitRepository(fileDb).addKit(
      name: 'Zero',
      manufacturer: 'Tamiya',
      reference: '61016',
      scale: '1/48',
      status: KitStatus.notStarted,
    );
    await fileDb.customStatement(
      "INSERT INTO palette_swatches (kit_id, number, manual_code) "
      "VALUES ($kit, 1, 'XF-2')",
    );
    await undoVersion33(fileDb);
    await fileDb.customStatement('PRAGMA user_version = 32');
    await fileDb.close();

    fileDb = AppDatabase(NativeDatabase(file));
    final swatch = await fileDb.select(fileDb.paletteSwatches).getSingle();
    expect(swatch.addedForDecal, isFalse);
    expect(swatch.manualCode, 'XF-2');
    await fileDb.close();
  });
}
