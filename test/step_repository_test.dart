import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/manual/manual_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

void main() {
  late AppDatabase db;
  late StepRepository steps;
  late ManualRepository manual;
  late int kitId;
  late List<int> pageIds;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    steps = StepRepository(db);
    manual = ManualRepository(db);
    kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Kit',
            manufacturer: '',
            reference: '',
            scale: '',
          ),
        );
    pageIds = await manual.addPages(kitId, [
      (path: 'p1.jpg', width: 100, height: 140),
      (path: 'p2.jpg', width: 100, height: 140),
    ]);
  });
  tearDown(() => db.close());

  ZoneRect rect(double left, double top, double width, double height) =>
      (left: left, top: top, width: width, height: height);

  Future<List<StepWithZones>> list() => steps.watchSteps(kitId).first;
  Future<List<int>> numbers() async => [
    for (final s in await list()) s.step.number,
  ];
  Future<StepWithZones> stepNumber(int n) async =>
      (await list()).firstWhere((s) => s.step.number == n);

  test('steps are numbered in the order they are drawn', () async {
    await steps.addStep(kitId, pageIds[0], rect(0, 0, 0.5, 0.5));
    await steps.addStep(kitId, pageIds[0], rect(0.5, 0, 0.5, 0.5));
    final all = await list();
    expect([for (final s in all) s.step.number], [1, 2]);
    expect(all.first.zones.single.width, 0.5);
  });

  test('a step can span two pages, once per page', () async {
    final zoneId = (await steps.addStep(
      kitId,
      pageIds[0],
      rect(0, 0.5, 1, 0.5),
    )).zoneId;
    final step = (await list()).single.step;
    await steps.addZone(step.id, pageIds[1], rect(0, 0, 1, 0.3));
    expect((await list()).single.zones, hasLength(2));
    expect(
      () => steps.addZone(step.id, pageIds[1], rect(0, 0.5, 1, 0.3)),
      throwsA(isA<ZoneExistsException>()),
    );
    expect(zoneId, isPositive);
  });

  test('merging joins zones on the same page into one rectangle', () async {
    await steps.addStep(kitId, pageIds[0], rect(0.1, 0.1, 0.2, 0.2));
    await steps.addStep(kitId, pageIds[0], rect(0.5, 0.5, 0.2, 0.2));
    await steps.addStep(kitId, pageIds[1], rect(0, 0, 1, 1));
    final first = await stepNumber(1);
    final second = await stepNumber(2);

    await steps.mergeSteps(first.step, second.step);

    expect(await numbers(), [1, 2]);
    final zone = (await stepNumber(1)).zones.single;
    expect(zone.left, closeTo(0.1, 1e-9));
    expect(zone.top, closeTo(0.1, 1e-9));
    expect(zone.width, closeTo(0.6, 1e-9));
    expect(zone.height, closeTo(0.6, 1e-9));
  });

  test('cutting a zone makes the next step and shifts the others', () async {
    await steps.addStep(kitId, pageIds[0], rect(0, 0, 1, 0.8));
    await steps.addStep(kitId, pageIds[1], rect(0, 0, 1, 1));
    final first = (await stepNumber(1)).zones.single;

    await steps.splitZone(first, horizontal: true, at: 0.5);

    expect(await numbers(), [1, 2, 3]);
    final top = (await stepNumber(1)).zones.single;
    final bottom = (await stepNumber(2)).zones.single;
    expect((top.top, top.height), (0.0, 0.5));
    expect(bottom.top, 0.5);
    expect(bottom.height, closeTo(0.3, 1e-9));
    expect((await stepNumber(3)).zones.single.pageId, pageIds[1]);
  });

  test('a step can be renumbered and deleted', () async {
    for (var i = 0; i < 3; i++) {
      await steps.addStep(kitId, pageIds[0], rect(0, i / 3, 1, 0.3));
    }
    final third = await stepNumber(3);
    await steps.setNumber(third.step, 1);
    expect((await stepNumber(1)).step.id, third.step.id);

    await steps.deleteStep((await stepNumber(2)).step);
    expect(await numbers(), [1, 2]);
  });

  test('deleting the last zone of a step deletes the step', () async {
    await steps.addStep(kitId, pageIds[0], rect(0, 0, 1, 0.5));
    await steps.addStep(kitId, pageIds[0], rect(0, 0.5, 1, 0.5));
    await steps.deleteZone((await stepNumber(1)).zones.single);
    expect(await numbers(), [1]);
  });

  test('deleting or cropping a page removes its zones', () async {
    await steps.addStep(kitId, pageIds[0], rect(0, 0, 1, 0.5));
    await steps.addStep(kitId, pageIds[1], rect(0, 0, 1, 0.5));
    await steps.addStep(kitId, pageIds[1], rect(0, 0.5, 1, 0.5));

    await manual.replaceImage(pageIds[1], path: 'new.jpg', width: 1, height: 1);
    expect(await numbers(), [1]);

    final pages = await manual.watchPages(kitId).first;
    await manual.deletePage(pages.first);
    expect(await list(), isEmpty);
  });

  test('resetting the manual removes the whole cutting', () async {
    await steps.addStep(kitId, pageIds[0], rect(0, 0, 1, 0.5));
    await manual.deleteAllPages(kitId);
    expect(await list(), isEmpty);
  });

  test('a step drawn between two others takes its place', () async {
    // Step 2 was missed by the reading: steps 1 and "2" (really 3) exist.
    await steps.addStep(kitId, pageIds[0], rect(0, 0, 1, 0.3));
    await steps.addStep(kitId, pageIds[0], rect(0, 0.7, 1, 0.3));
    await steps.addStep(kitId, pageIds[1], rect(0, 0, 1, 0.5));
    final added = await steps.addStep(kitId, pageIds[0], rect(0, 0.35, 1, 0.3));
    expect(added.number, 2);
    expect(added.shifted, isTrue);
    final tops = [for (final s in await list()) s.zones.single.top];
    expect(tops, [0, 0.35, 0.7, 0]);
    expect([for (final s in await list()) s.step.number], [1, 2, 3, 4]);

    // On a row, left to right; after the last one, nothing moves.
    final right = await steps.addStep(
      kitId,
      pageIds[0],
      rect(0.6, 0.0, 0.3, 0.25),
    );
    expect(right.number, 2);
    final last = await steps.addStep(kitId, pageIds[1], rect(0, 0.6, 1, 0.3));
    expect((last.number, last.shifted), (6, false));
  });
}
