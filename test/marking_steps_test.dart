import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

import 'support/schema_undo.dart';

/// Brick 10a: the box decal sheet, and marking pages at the cutting.
void main() {
  late AppDatabase db;
  late int kitId;
  late List<int> pages;

  Future<int> newKit(AppDatabase db) => KitRepository(db).addKit(
    name: 'Supermarine Spitfire Mk.I',
    manufacturer: 'Tamiya',
    reference: '61119',
    scale: '1/48',
    status: KitStatus.preparing,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    kitId = await newKit(db);
    pages = [
      for (var n = 1; n <= 4; n++)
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
  });
  tearDown(() => db.close());

  StepRepository steps() => StepRepository(db);
  MarkingRepository marking() => MarkingRepository(db);

  test('a new kit comes with the decal sheet of its box', () async {
    final sheets = await db.select(db.decalSheets).get();
    expect(sheets, hasLength(1));
    expect(sheets.single.origin, DecalSheetOrigin.kit);
    expect(sheets.single.kitId, kitId);
  });

  test('a marking page joins the marking step of its scheme', () async {
    await steps().addStep(kitId, pages[0], wholePage);
    await marking().setPageMarking(kitId, pages[2], scheme: 'B');
    await marking().setPageMarking(kitId, pages[3], scheme: 'B');

    // One marking step over two pages, never among the assembly steps.
    final marks = await marking().watchMarkingSteps(kitId).first;
    expect(marks, hasLength(1));
    expect(marks.single.step.kind, StepKind.marking);
    expect(marks.single.step.scheme, 'B');
    expect(
      [for (final z in marks.single.zones) z.pageId],
      [pages[2], pages[3]],
    );
    expect(marks.single.zones.first.width, 1);
    expect(markingName(marks.single.step.scheme), 'Marquage final (B)');
    final assembly = await steps().watchSteps(kitId).first;
    expect([for (final s in assembly) s.step.number], [1]);

    // A step added before keeps the assembly numbers continuous.
    await steps().addStep(kitId, pages[1], wholePage);
    expect(
      [for (final s in await steps().watchSteps(kitId).first) s.step.number],
      [1, 2],
    );
    expect(
      (await marking().watchMarkingSteps(kitId).first).single.step.number,
      markingStepBase,
    );
  });

  test('a page changing scheme moves to the other marking step', () async {
    await marking().setPageMarking(kitId, pages[2], scheme: 'B');
    await marking().setPageMarking(kitId, pages[3], scheme: 'B');
    await marking().setPageMarking(kitId, pages[3], scheme: 'A');
    final marks = await marking().watchMarkingSteps(kitId).first;
    expect([for (final s in marks) s.step.scheme], ['B', 'A']);
    expect([for (final s in marks) s.zones.length], [1, 1]);

    // Back to all schemes, then no longer a marking page: the step goes.
    await marking().setPageMarking(kitId, pages[3]);
    await marking().clearPageMarking(kitId, pages[3]);
    final left = await marking().watchMarkingSteps(kitId).first;
    expect([for (final s in left) s.step.scheme], ['B']);
  });

  test('a page with step zones is refused, as drawing on a marking '
      'page', () async {
    await steps().addStep(kitId, pages[0], wholePage);
    expect(
      () => marking().setPageMarking(kitId, pages[0], scheme: 'A'),
      throwsA(isA<PageHasStepsException>()),
    );
    await marking().setPageMarking(kitId, pages[1], scheme: 'A');
    expect(
      () => steps().addStep(kitId, pages[1], wholePage),
      throwsA(isA<MarkingPageException>()),
    );
    final first = (await steps().watchSteps(kitId).first).single.step;
    expect(
      () => steps().addZone(first.id, pages[1], wholePage),
      throwsA(isA<MarkingPageException>()),
    );
  });

  test('the reading leaves marking pages alone', () async {
    await marking().setPageMarking(kitId, pages[3], scheme: 'A');
    expect(await steps().hasOwnSteps(kitId), isFalse);
    final count = await steps().replaceWithProposedSteps(kitId, [
      {pages[0]: wholePage},
      {pages[3]: wholePage},
    ]);
    expect(count, 1);
    expect(await marking().watchMarkingSteps(kitId).first, hasLength(1));
  });

  test('a marking step left without a page goes with it', () async {
    await marking().setPageMarking(kitId, pages[3], scheme: 'A');
    await (db.delete(db.manualPages)..where((p) => p.id.equals(pages[3]))).go();
    await removeEmptySteps(db, kitId);
    expect(await marking().watchMarkingSteps(kitId).first, isEmpty);
  });

  test('31 → 32: every kit gets its box sheet', () async {
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var fileDb = AppDatabase(NativeDatabase(file));
    final id = await newKit(fileDb);
    await undoVersion32(fileDb);
    await fileDb.customStatement('PRAGMA user_version = 31');
    await fileDb.close();

    fileDb = AppDatabase(NativeDatabase(file));
    final sheets = await fileDb.select(fileDb.decalSheets).get();
    expect(
      [for (final s in sheets) (s.origin, s.kitId)],
      [(DecalSheetOrigin.kit, id)],
    );
    final kit = await fileDb.select(fileDb.kits).getSingle();
    expect(kit.groupDecalSessions, isFalse);
    await fileDb.close();
  });
}
