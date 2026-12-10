import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/finish_step.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';

/// Ergonomics lot 8: steps finished out of order, own assembly order, paint
/// after assembly unlocked by the step finished.
void main() {
  late AppDatabase db;
  late PlacementRepository placements;
  late StepRepository steps;
  late StepLinkRepository links;
  late int kitId;
  late int pageId;
  late int black;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    placements = PlacementRepository(db);
    steps = StepRepository(db);
    links = StepLinkRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Audi R8 LMS GT3',
      manufacturer: 'Platz',
      reference: 'PN24001',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    // Eight steps, one eighth of the page each.
    for (var i = 0; i < 8; i++) {
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: i / 8,
        width: 1,
        height: 1 / 8,
      ));
    }
    black = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: 'H12');
  });
  tearDown(() => db.close());

  Future<int> stepId(int number) async => (await steps.watchSteps(kitId).first)
      .firstWhere((s) => s.step.number == number)
      .step
      .id;

  /// 5–6 is a sub-assembly taken up at 7.
  Future<void> subassembly() async {
    await links.setStartsSubassembly(await stepId(5), true);
    await links.addLink(
      stepId: await stepId(7),
      fromStepId: await stepId(6),
      pageId: pageId,
      box: (left: 0.5, top: 0.8, width: 0.04, height: 0.03),
    );
  }

  Future<KitProgress> progress() async => KitProgress(
    steps: await steps.watchSteps(kitId).first,
    placements: await placements.watchPlacements(kitId).first,
    swatches: await PaletteRepository(db).watchSwatches(kitId).first,
    marks: await placements.watchColourMarks(kitId).first,
    parts: await placements.watchPlacedParts(kitId).first,
    links: await links.watchLinks(kitId).first,
  );

  Future<List<int>> numbers(Iterable<int> ids) async {
    final p = await progress();
    return [for (final id in ids) p.numberOf(id)];
  }

  test('5–6 moved after 2: the workbench follows the own order', () async {
    await subassembly();
    await steps.setMountAfter(await stepId(5), await stepId(2));
    var p = await progress();
    expect(
      [for (final s in p.ordered) s.step.number],
      [1, 2, 5, 6, 3, 4, 7, 8],
    );
    await steps.setStepsDone([await stepId(1), await stepId(2)], true);
    p = await progress();
    expect(p.current!.step.number, 5);
    expect([for (final s in p.currentAndNext) s.step.number], [5, 6]);
    expect(p.nextAfter(await stepId(6))!.step.number, 3);
  });

  test('steps finished out of order: 6 before 3', () async {
    await subassembly();
    await steps.setStepsDone([
      await stepId(1),
      await stepId(2),
      await stepId(5),
      await stepId(6),
    ], true);
    final p = await progress();
    expect(p.current!.step.number, 3);
    // From 4, the next one not finished is 7 (5 and 6 are done).
    expect(p.nextAfter(await stepId(4))!.step.number, 7);
    expect([for (final s in p.currentAndNext) s.step.number], [3, 4]);
    // From the last step, back to the first one not finished.
    expect(p.nextAfter(await stepId(8))!.step.number, 3);
  });

  test('steps to finish before: the chain and what is taken up', () async {
    await subassembly();
    await steps.setDone(await stepId(1), true);
    final p = await progress();
    expect(
      [for (final s in p.unfinishedBefore(await stepId(6))) s.step.number],
      [5],
    );
    expect(
      [for (final s in p.unfinishedBefore(await stepId(7))) s.step.number],
      [2, 3, 4, 5, 6],
    );
    expect(p.unfinishedBefore(await stepId(5)), isEmpty);
  });

  test('after assembly: available once its step is finished', () async {
    await subassembly();
    final s6 = await stepId(6);
    final c3 = await placements.addPlacement(
      kitId: kitId,
      stepId: s6,
      pageId: pageId,
      swatchId: black,
      partReference: 'C3',
      x: 0.5,
      y: 0.7,
    );
    await placements.setColours(c3, {black}, paintAfter: {black: s6});
    var p = await progress();
    final colour = p.placementsOf(s6).single;
    expect(p.isAvailable(colour), isFalse);
    expect(p.dueOnArrival(await stepId(7)), isEmpty);

    // 6 finished before 2: the colour is available at once, due on
    // arriving at 7, which takes 5–6 up, not at 2.
    await steps.setDone(s6, true);
    p = await progress();
    expect(p.isAvailable(colour), isTrue);
    expect(
      [for (final c in p.dueOnArrival(await stepId(7))) c.partLabel],
      ['C3'],
    );
    expect(p.dueOnArrival(await stepId(2)), isEmpty);
    // Just finished, not read back yet: counted as finished.
    await steps.setDone(s6, false);
    p = await progress();
    expect(p.dueOnArrival(await stepId(7), alsoDone: {s6}), hasLength(1));
  });

  test('a place removed with its step goes back to the manual order', () async {
    await subassembly();
    final s2 = await stepId(2);
    await steps.setMountAfter(await stepId(5), s2);
    final two = (await steps.watchSteps(kitId).first)[1].step;
    await steps.deleteStep(two);
    final all = await steps.watchSteps(kitId).first;
    expect(all.every((s) => s.step.mountAfterStepId == null), isTrue);
  });

  test('a merged step: its place goes to the step kept', () async {
    await subassembly();
    final all = (await steps.watchSteps(kitId).first)
        .map((s) => s.step)
        .toList();
    await steps.setMountAfter(all[4].id, all[2].id);
    // 3 and 4 merged into 3: 5–6 is built after 3.
    await steps.mergeSteps(all[2], all[3]);
    final p = await progress();
    expect(p.stepOf(all[4].id)!.step.mountAfterStepId, all[2].id);
    // After 3 is now its place in the manual: not « avancé ».
    expect(await numbers(p.order.steps), [1, 2, 3, 4, 5, 6, 7]);
    expect(p.order.isManualOrder, isTrue);
  });

  test('no longer a sub-assembly: no place of its own', () async {
    await subassembly();
    final s5 = await stepId(5);
    await steps.setMountAfter(s5, await stepId(2));
    await links.setStartsSubassembly(s5, false);
    final p = await progress();
    expect(p.stepOf(s5)!.step.mountAfterStepId, isNull);
  });

  test('back to the manual order, and « Annuler »', () async {
    await subassembly();
    final s5 = await stepId(5);
    await steps.setMountAfter(s5, await stepId(2));
    final cleared = await steps.resetMountOrder(kitId);
    expect((await progress()).order.isManualOrder, isTrue);
    await steps.restoreMountOrder(cleared);
    expect((await progress()).order.isManualOrder, isFalse);
  });

  testWidgets('the warning lists the steps not finished, never blocks', (
    tester,
  ) async {
    FinishChoice? answer;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answer = await showDialog<FinishChoice>(
              context: context,
              builder: (_) =>
                  const FinishStepDialog(stepNumber: 8, before: [6, 7]),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'L’étape 8 se monte sur les étapes 6 et 7, pas encore terminées.',
      ),
      findsOneWidget,
    );
    expect(find.text('Seulement l’étape 8'), findsOneWidget);
    await tester.tap(find.text('Terminer 6, 7 et 8'));
    await tester.pumpAndSettle();
    expect(answer, FinishChoice.all);
  });
}
