import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/markers/training_boxes.dart';
import 'package:scaleshade/features/placements/decal_keypad.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

/// Brick 10b: decals laid with the "Décal" tool, linked on a marking page.
void main() {
  late AppDatabase db;
  late int kitId;
  late List<int> pages;
  late DecalRepository decals;
  late int boxSheet;

  const box = (left: 0.4, top: 0.4, width: 0.04, height: 0.03);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    kitId = await KitRepository(db).addKit(
      name: 'Supermarine Spitfire Mk.I',
      manufacturer: 'Tamiya',
      reference: '61119',
      scale: '1/48',
      status: KitStatus.preparing,
    );
    pages = [
      for (var n = 1; n <= 3; n++)
        await db
            .into(db.manualPages)
            .insert(
              ManualPagesCompanion.insert(
                kitId: kitId,
                pageNumber: n,
                imagePath: 'p$n.jpg',
              ),
            ),
    ];
    decals = DecalRepository(db);
    boxSheet = await decals.boxSheetOf(kitId);
  });
  tearDown(() => db.close());

  Future<List<StepWithZones>> assembly() =>
      StepRepository(db).watchSteps(kitId).first;

  Future<int> lay(int stepId, int pageId, String number, {int? linkTo}) =>
      decals.placeDecal(
        kitId: kitId,
        stepId: stepId,
        pageId: pageId,
        sheetId: boxSheet,
        number: number,
        box: box,
        scheme: 'B',
        linkedPlacementId: linkTo,
      );

  test('the box sheet is the one made with the kit', () async {
    final sheets = await decals.watchSheets(kitId).first;
    expect([for (final s in sheets) s.id], [boxSheet]);
    expect(sheetLabel(sheets.single, sheets), 'Boîte');
  });

  test('a decal is born at its first placement, once per number', () async {
    await StepRepository(db).addStep(kitId, pages[0], wholePage);
    final step = (await assembly()).single.step.id;
    await lay(step, pages[0], '14');
    await lay(step, pages[0], ' 14 ');
    await lay(step, pages[0], '14a');
    await lay(step, pages[0], '14A');
    await lay(step, pages[0], 'KB-3');

    final placed = await decals.watchPlacedDecals(kitId).first;
    // Free numbers, kept as typed; case does not make another decal.
    expect(
      [for (final d in placed) d.number],
      ['14', '14', '14a', '14a', 'KB-3'],
    );
    expect(await db.select(db.decals).get(), hasLength(3));
    expect(sameDecalNumber('14A', '14a'), isTrue);
    expect(placed.first.placement.scheme, 'B');
    expect(placed.first.placement.state, DecalState.todo);
  });

  test('a marker of the marking page is linked to the step placement, '
      'and goes with it', () async {
    await StepRepository(db).addStep(kitId, pages[0], wholePage);
    await MarkingRepository(db).setPageMarking(kitId, pages[2], scheme: 'B');
    final step = (await assembly()).single.step.id;
    final marking = (await MarkingRepository(
      db,
    ).watchMarkingSteps(kitId).first).single.step;
    final atStep = await lay(step, pages[0], '15');

    var placed = await decals.watchPlacedDecals(kitId).first;
    final candidates = linkCandidates(
      decals: placed,
      assemblyStepIds: {step},
      sheetId: boxSheet,
      number: '15',
      markingScheme: 'B',
    );
    expect([for (final c in candidates) c.id], [atStep]);
    // Another scheme's marking does not take it.
    expect(
      linkCandidates(
        decals: placed,
        assemblyStepIds: {step},
        sheetId: boxSheet,
        number: '15',
        markingScheme: 'A',
      ),
      isEmpty,
    );

    final linked = await lay(marking.id, pages[2], '15', linkTo: atStep);
    placed = await decals.watchPlacedDecals(kitId).first;
    // Linked once: no second candidate for the same placement.
    expect(
      linkCandidates(
        decals: placed,
        assemblyStepIds: {step},
        sheetId: boxSheet,
        number: '15',
        markingScheme: 'B',
      ),
      isEmpty,
    );

    final removed = await decals.deletePlacement(atStep);
    expect([for (final r in removed) r.placement.id], [atStep, linked]);
    expect(await decals.watchPlacedDecals(kitId).first, isEmpty);
    expect(await db.select(db.decals).get(), isEmpty);

    await decals.restore(removed);
    placed = await decals.watchPlacedDecals(kitId).first;
    expect([for (final d in placed) d.id], [atStep, linked]);
    expect(placed.last.linkedTo, atStep);

    await decals.unlink(linked);
    placed = await decals.watchPlacedDecals(kitId).first;
    expect(placed.last.linked, isFalse);
  });

  test('decals follow a merged or split step', () async {
    final steps = StepRepository(db);
    await steps.addStep(kitId, pages[0], (
      left: 0,
      top: 0,
      width: 1,
      height: 0.5,
    ));
    await steps.addStep(kitId, pages[0], (
      left: 0,
      top: 0.5,
      width: 1,
      height: 0.5,
    ));
    var all = await assembly();
    await lay(all[1].step.id, pages[0], '7');
    await steps.mergeSteps(all[0].step, all[1].step);
    all = await assembly();
    expect(all, hasLength(1));
    var placed = await decals.watchPlacedDecals(kitId).first;
    expect(placed.single.placement.stepId, all.single.step.id);

    // Cut above the decal's box: it goes to the new step.
    await steps.splitZone(all.single.zones.single, horizontal: true, at: 0.3);
    all = await assembly();
    placed = await decals.watchPlacedDecals(kitId).first;
    expect(placed.single.placement.stepId, all[1].step.id);
    expect(await steps.hasOwnSteps(kitId), isTrue);
  });

  test('decal boxes go in the training export', () async {
    await StepRepository(db).addStep(kitId, pages[0], wholePage);
    await lay((await assembly()).single.step.id, pages[0], '3');
    final training = await kitTraining(db, kitId);
    final boxes = training[pages[0]]!.boxes;
    expect(
      boxes.where((b) => b.source == TrainingSource.decal).single.kind,
      MarkerKind.decalMarker,
    );
  });

  test('the pad types 14, then 14a, 14b', () {
    var n = '';
    for (final key in ['1', '4', 'L']) {
      n = DecalKeypad.applyKey(n, key);
    }
    expect(n, '14a');
    n = DecalKeypad.applyKey(n, 'L');
    expect(n, '14b');
    // Digits may follow a letter (A12 starts on the keyboard).
    expect(DecalKeypad.applyKey('A1', '2'), 'A12');
    expect(DecalKeypad.applyKey('14Z', 'L'), '14A');
    expect(DecalKeypad.applyKey('', 'L'), '');
    expect(DecalKeypad.applyKey(n, '<'), '14');
    expect(DecalKeypad.applyKey(n, 'C'), '');
  });

  test('decal numbers sort as printed', () {
    final numbers = ['A12', '21', '14b', 'B1', '3', '14', '14a', 'A2'];
    numbers.sort(compareDecalNumbers);
    expect(numbers, ['3', '14', '14a', '14b', '21', 'A2', 'A12', 'B1']);
  });
}
