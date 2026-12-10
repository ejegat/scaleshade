import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/colour_session.dart';
import 'package:scaleshade/features/workbench/finish_step.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';
import 'package:scaleshade/features/workbench/painted_parts.dart';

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

  /// H12 on B5 (step 3), D1 (step 7), A3 (step 1, painted) before
  /// assembly, and on C3 after step 6, in sub-assembly 5–6.
  Future<Map<String, int>> blackParts() async {
    await subassembly();
    final ids = <String, int>{};
    for (final (part, step) in [('B5', 3), ('D1', 7), ('A3', 1), ('C3', 6)]) {
      ids[part] = await placements.addPlacement(
        kitId: kitId,
        stepId: await stepId(step),
        pageId: pageId,
        swatchId: black,
        partReference: part,
        x: 0.5,
        y: step / 8,
      );
    }
    await placements.setColours(
      ids['C3']!,
      {black},
      paintAfter: {black: await stepId(6)},
    );
    final a3 = (await placements.watchPlacements(kitId).first).firstWhere(
      (c) => c.partLabel == 'A3',
    );
    await placements.setPainted([a3.id], true);
    return ids;
  }

  test('session: ready on every step, after once its step is done', () async {
    await blackParts();
    var p = await progress();
    var session = ColourSession(p, black);
    String groupOf(String part) => session
        .groupOf(session.colours.firstWhere((c) => c.partLabel == part))
        .name;
    expect(
      [for (final c in session.colours) c.partLabel],
      ['A3', 'B5', 'C3', 'D1'],
    );
    expect(
      [groupOf('A3'), groupOf('B5'), groupOf('C3'), groupOf('D1')],
      ['done', 'ready', 'after', 'ready'],
    );
    final c3 = session.colours.firstWhere((c) => c.partLabel == 'C3');
    expect(session.canTick(c3), isFalse);
    expect(session.stepText(c3), 'après l’étape 6');

    // Screen 8: C3 waits for step 6, « après l'étape 6 ».
    var parts = PaintedParts(
      progress: p,
      placements: await placements.watchPlacements(kitId).first,
      sprues: const [],
      swatches: await PaletteRepository(db).watchSwatches(kitId).first,
    );
    var c3Part = parts.parts.firstWhere((x) => x.reference == 'C3');
    expect(c3Part.state, PartState.afterStep);
    expect(c3Part.waitingFor, 6);
    expect(
      parts.parts.firstWhere((x) => x.reference == 'B5').state,
      PartState.later,
    );

    // 6 finished before 3: C3 can be ticked, and is no longer waiting.
    await steps.setDone(await stepId(6), true);
    p = await progress();
    session = ColourSession(p, black);
    expect(session.canTick(session.colours[2]), isTrue);
    parts = PaintedParts(
      progress: p,
      placements: await placements.watchPlacements(kitId).first,
      sprues: const [],
      swatches: await PaletteRepository(db).watchSwatches(kitId).first,
    );
    c3Part = parts.parts.firstWhere((x) => x.reference == 'C3');
    expect(c3Part.state, PartState.later);
  });

  testWidgets('session: tick, tick all, undo; ticked parts stay in place', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(blackParts);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: ColourSessionScreen(kitId: kitId, swatchId: black),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Séance H12'), findsOneWidget);
    expect(find.text('PRÊT À PEINDRE · 2 pièces, toutes étapes'), findsOne);
    expect(find.text('APRÈS MONTAGE · 1'), findsOneWidget);
    expect(find.text('DÉJÀ PEINT · 1'), findsOneWidget);

    /// Lets the database answer, then the screen redraw.
    Future<void> settle() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    Future<bool> painted(String part) async {
      final all = await tester.runAsync(
        () => placements.watchPlacements(kitId).first,
      );
      return all!.firstWhere((c) => c.partLabel == part).isPainted;
    }

    // C3 waits for step 6: a touch does nothing.
    await tester.tap(find.text('C3'));
    await settle();
    expect(await painted('C3'), isFalse);

    // B5 ticked: it stays in « Prêt à peindre ».
    await tester.tap(find.text('B5'));
    await settle();
    expect(await painted('B5'), isTrue);
    expect(find.text('étape 3 · cochée à l’instant'), findsOneWidget);
    expect(find.text('DÉJÀ PEINT · 1'), findsOneWidget);
    expect(find.text('PRÊT À PEINDRE · 2 pièces, toutes étapes'), findsOne);

    // « Tout marquer peint » ticks D1, « Annuler » takes it back.
    await tester.tap(find.text('Tout marquer peint'));
    await settle();
    expect(await painted('D1'), isTrue);
    expect(find.text('1 pièce marquée peinte en H12'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await settle();
    expect(await painted('D1'), isFalse);
    expect(await painted('B5'), isTrue);

    // A second touch unticks B5.
    await tester.tap(find.text('B5'));
    await settle();
    expect(await painted('B5'), isFalse);
    await tester.tap(find.text('Terminer la séance'));
    await settle();
    // The last notice goes by itself (lot 1); unmount so drift stream
    // queries are cancelled before the test ends.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });

  // Ergonomics lot 11: steps to assemble without paint.

  /// Two sub-assemblies: 3–4 taken up at 5, 6–7 taken up at 8; the main
  /// line is 1, 2, 5, 8.
  Future<void> twoSubassemblies() async {
    await links.setStartsSubassembly(await stepId(3), true);
    await links.addLink(
      stepId: await stepId(5),
      fromStepId: await stepId(4),
      pageId: pageId,
      box: (left: 0.5, top: 0.55, width: 0.04, height: 0.03),
    );
    await links.setStartsSubassembly(await stepId(6), true);
    await links.addLink(
      stepId: await stepId(8),
      fromStepId: await stepId(7),
      pageId: pageId,
      box: (left: 0.5, top: 0.9, width: 0.04, height: 0.03),
    );
  }

  /// Places part [reference] in black at step [number]; [after]: the step
  /// number it is painted after. Returns the colour's id.
  Future<int> placeBlack(int number, String reference, {int? after}) async {
    final s = await stepId(number);
    final placement = await placements.addPlacement(
      kitId: kitId,
      stepId: s,
      pageId: pageId,
      swatchId: black,
      partReference: reference,
      x: 0.5,
      y: number / 8,
    );
    if (after != null) {
      await placements.setColours(
        placement,
        {black},
        paintAfter: {black: await stepId(after)},
      );
    }
    final p = await progress();
    return p.placementsOf(s).firstWhere((c) => c.partLabel == reference).id;
  }

  Future<List<int>> readyNumbers() async => [
    for (final s in (await progress()).readyToMountSteps) s.step.number,
  ];

  test('paint-free: bare parts, colours after, ticked colours', () async {
    await twoSubassemblies();
    final c1 = await placeBlack(2, 'A1');
    await placeBlack(3, 'B1', after: 3);
    var p = await progress();
    expect(p.tree.mainLine, [
      for (final n in [1, 2, 5, 8]) await stepId(n),
    ]);
    expect(p.paintFree(await stepId(1)), isTrue); // nothing placed
    expect(p.paintFree(await stepId(2)), isFalse); // A1 to paint before
    expect(p.paintFree(await stepId(3)), isTrue); // painted after
    expect(
      [for (final s in p.afterSwatchesOf(await stepId(3))) s.manualCode],
      ['H12'],
    );
    await placements.setPainted([c1], true);
    p = await progress();
    expect(p.paintFree(await stepId(2)), isTrue);
    expect(p.afterSwatchesOf(await stepId(2)), isEmpty);
    // A finished step is no longer shown.
    await steps.setDone(await stepId(1), true);
    p = await progress();
    expect(p.paintFree(await stepId(1)), isFalse);
  });

  test(
    'paint-free: a colour mark painted before, without a part, counts',
    () async {
      final s5 = await stepId(5);
      final mark = await placements.addColourMark(
        stepId: s5,
        pageId: pageId,
        swatchId: black,
        left: 0.1,
        top: 0.55,
        width: 0.05,
        height: 0.03,
      );
      expect((await progress()).paintFree(s5), isFalse);
      await placements.setMarkPaintAfter(mark, s5);
      final p = await progress();
      expect(p.paintFree(s5), isTrue);
      expect([for (final s in p.afterSwatchesOf(s5)) s.manualCode], ['H12']);
    },
  );

  test(
    'paint-free: a mark beside a part of its colour follows the part',
    () async {
      // The Shelby's step 14: parts painted after, the printed marks left
      // « avant montage ».
      final s5 = await stepId(5);
      await placeBlack(5, 'D4', after: 5);
      await placements.addColourMark(
        stepId: s5,
        pageId: pageId,
        swatchId: black,
        left: 0.1,
        top: 0.55,
        width: 0.05,
        height: 0.03,
      );
      expect((await progress()).paintFree(s5), isTrue);
      // A mark of another colour, without a part: to paint.
      final red = await PaletteRepository(db)
          .addSwatch(kitId: kitId, manualCode: 'H3');
      await placements.addColourMark(
        stepId: s5,
        pageId: pageId,
        swatchId: red,
        left: 0.2,
        top: 0.55,
        width: 0.05,
        height: 0.03,
      );
      expect((await progress()).paintFree(s5), isFalse);
    },
  );

  test('ready to mount: start of a sub-assembly, steps right before', () async {
    await twoSubassemblies();
    // Nothing finished: the first step and the two starts.
    expect(await readyNumbers(), [1, 3, 6]);
    expect((await progress()).readyToMount(await stepId(4)), isFalse);

    await steps.setStepsDone([await stepId(1), await stepId(3)], true);
    expect(await readyNumbers(), [2, 4, 6]);
    // 5 goes on from 2 and takes 3–4 up: both must be finished.
    await steps.setDone(await stepId(2), true);
    expect((await progress()).readyToMount(await stepId(5)), isFalse);
    await steps.setDone(await stepId(4), true);
    expect(await readyNumbers(), [5, 6]);
  });

  test('ready to mount: a colour after a finished step waits', () async {
    await twoSubassemblies();
    final c = await placeBlack(4, 'B2', after: 4);
    await steps.setStepsDone([
      await stepId(1),
      await stepId(2),
      await stepId(3),
      await stepId(4),
    ], true);
    var p = await progress();
    // 5 has nothing of its own to paint, but B2 is due before fitting 3–4.
    expect(p.paintFree(await stepId(5)), isTrue);
    expect(p.readyToMount(await stepId(5)), isFalse);
    await placements.setPainted([c], true);
    p = await progress();
    expect(p.readyToMount(await stepId(5)), isTrue);
  });

  test('ready to mount: steps finished out of order', () async {
    await twoSubassemblies();
    // 7 finished without 6 (« seulement celle-ci »), 5 finished too.
    await steps.setStepsDone([await stepId(5), await stepId(7)], true);
    final p = await progress();
    expect(p.paintFree(await stepId(7)), isFalse);
    expect(p.readyToMount(await stepId(8)), isTrue);
    expect(p.readyToMount(await stepId(6)), isTrue);
  });

  test('ready to mount follows the own assembly order', () async {
    await twoSubassemblies();
    // 6–7 built right after 2.
    await steps.setMountAfter(await stepId(6), await stepId(2));
    final p = await progress();
    expect(
      [for (final s in p.ordered) s.step.number],
      [1, 2, 6, 7, 3, 4, 5, 8],
    );
    expect(await readyNumbers(), [1, 6, 3]);
    expect(p.paintFreeSteps, hasLength(8));
  });

  // Ergonomics lot 12: steps blocked by a paint to buy.

  Future<KitProgress> progressBuying(Set<int> toBuy) async => KitProgress(
    steps: await steps.watchSteps(kitId).first,
    placements: await placements.watchPlacements(kitId).first,
    swatches: await PaletteRepository(db).watchSwatches(kitId).first,
    marks: await placements.watchColourMarks(kitId).first,
    parts: await placements.watchPlacedParts(kitId).first,
    links: await links.watchLinks(kitId).first,
    toBuy: toBuy.contains,
  );

  test('blocked: only reachable steps, never paint-free as well', () async {
    await twoSubassemblies();
    // Black to buy: before at 1, 4 and 6; after 3 at 3.
    for (final (n, ref) in [(1, 'A1'), (4, 'B4'), (6, 'C6')]) {
      await placeBlack(n, ref);
    }
    await placeBlack(3, 'B3', after: 3);
    var p = await progressBuying({black});
    expect([for (final s in p.blockedSteps) s.step.number], [1, 6]);
    // 4 is not reachable (3 not finished): no marker.
    expect(p.blockedBy(await stepId(4)), isEmpty);
    expect(p.paintFree(await stepId(3)), isTrue);
    expect(
      [for (final s in p.blockingSwatchesOf(await stepId(1))) s.manualCode],
      ['H12'],
    );

    // 3 finished: 4 is reachable and blocked; 5 is not reachable yet.
    await steps.setDone(await stepId(3), true);
    p = await progressBuying({black});
    expect([for (final s in p.blockedSteps) s.step.number], [1, 4, 6]);

    // 4 painted, 4 finished out of order (2 is not): its colour after 3,
    // due on fitting 3–4, blocks nothing at 5 while 2 is not finished.
    await steps.setDone(await stepId(4), true);
    p = await progressBuying({black});
    expect(p.reachable(await stepId(5)), isFalse);
    await steps.setStepsDone([await stepId(1), await stepId(2)], true);
    p = await progressBuying({black});
    // 5 has nothing of its own, but B3 (after 3) is due and to buy:
    // blocked, so neither paint-free nor ready.
    expect(p.blockedBy(await stepId(5)).single.partLabel, 'B3');
    expect(p.paintFree(await stepId(5)), isFalse);
    expect(p.readyToMount(await stepId(5)), isFalse);
    // Nothing to buy: no step is blocked.
    p = await progressBuying({});
    expect(p.blockedSteps, isEmpty);
    expect(p.paintFree(await stepId(5)), isTrue);
  });

  test('unblocks: most steps first, then by swatch number', () async {
    await twoSubassemblies();
    final red = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: 'H3');
    await placeBlack(1, 'A1');
    final s6 = await stepId(6);
    for (final (n, ref) in [(3, 'B3'), (6, 'C6')]) {
      await placements.addPlacement(
        kitId: kitId,
        stepId: await stepId(n),
        pageId: pageId,
        swatchId: red,
        partReference: ref,
        x: 0.3,
        y: n / 8,
      );
    }
    await placeBlack(6, 'C7');
    final p = await progressBuying({black, red});
    expect(p.blockedBy(s6), hasLength(2));
    expect(
      [for (final u in p.unblocks) '${u.swatch.manualCode} ${u.steps}'],
      ['H12 [1, 6]', 'H3 [3, 6]'],
    );
  });
}
