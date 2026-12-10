import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/manual/manual_repository.dart';
import 'package:scaleshade/features/markers/training_boxes.dart';
import 'package:scaleshade/features/markers/training_export.dart';
import 'package:scaleshade/features/placements/step_page_view.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

void main() {
  late AppDatabase db;
  late StepRepository steps;
  late StepLinkRepository links;
  late int kitId;
  late int pageId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    steps = StepRepository(db);
    links = StepLinkRepository(db);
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
    pageId = (await ManualRepository(
      db,
    ).addPages(kitId, [(path: 'p1.jpg', width: 100, height: 140)])).single;
    // Four steps side by side on the page: 1, 2, 3, 4.
    for (var i = 0; i < 4; i++) {
      await steps.addStep(kitId, pageId, (
        left: i * 0.25,
        top: 0,
        width: 0.25,
        height: 1,
      ));
    }
  });
  tearDown(() => db.close());

  Future<List<BuildStep>> all() async => [
    for (final s in await steps.watchSteps(kitId).first) s.step,
  ];
  Future<BuildStep> step(int n) async =>
      (await all()).firstWhere((s) => s.number == n);
  Future<List<StepLink>> list() => links.watchLinks(kitId).first;
  Future<Map<int, int>> numbers() async => {
    for (final s in await all()) s.id: s.number,
  };

  /// A reference in step [to] taking up step [from], boxed at [left].
  Future<int> link(int to, int from, {double left = 0.9}) async =>
      links.addLink(
        stepId: (await step(to)).id,
        fromStepId: (await step(from)).id,
        pageId: pageId,
        box: (left: left, top: 0.5, width: 0.04, height: 0.03),
      );

  group('refusals', () {
    test('a step number typed must exist and come before', () {
      expect(
        stepLinkRefusal(typed: null, current: 4, stepCount: 12),
        'Tapez d’abord le numéro de l’étape reprise.',
      );
      expect(
        stepLinkRefusal(typed: 15, current: 4, stepCount: 12),
        'Il n’y a pas d’étape 15 : la notice en compte 12.',
      );
      expect(
        stepLinkRefusal(typed: 0, current: 4, stepCount: 12),
        contains('pas d’étape 0'),
      );
      expect(
        stepLinkRefusal(typed: 4, current: 4, stepCount: 12),
        'Un renvoi reprend une étape antérieure : tapez un numéro de 1 à 3.',
      );
      expect(
        stepLinkRefusal(typed: 9, current: 4, stepCount: 12),
        contains('de 1 à 3'),
      );
      expect(
        stepLinkRefusal(typed: 2, current: 2, stepCount: 12),
        contains('seulement l’étape 1'),
      );
      expect(
        stepLinkRefusal(typed: 1, current: 1, stepCount: 12),
        'L’étape 1 ne reprend aucune étape.',
      );
      expect(stepLinkRefusal(typed: 3, current: 4, stepCount: 12), isNull);
    });

    test('a step never takes itself up', () async {
      final s = await step(2);
      expect(
        () => links.addLink(
          stepId: s.id,
          fromStepId: s.id,
          pageId: pageId,
          box: (left: 0, top: 0, width: 0.1, height: 0.1),
        ),
        throwsArgumentError,
      );
    });
  });

  test('a reference is added, moved, resized, removed and put back', () async {
    final id = await link(4, 2);
    await link(4, 1, left: 0.8);
    var saved = await list();
    expect(saved, hasLength(2));
    expect(saved.first.stepId, (await step(4)).id);
    expect(saved.first.fromStepId, (await step(2)).id);

    await links.updateBox(id, (left: 0.7, top: 0.1, width: 0.05, height: 0.04));
    final moved = (await list()).firstWhere((l) => l.id == id);
    expect((moved.left, moved.top, moved.width), (0.7, 0.1, 0.05));

    await links.deleteLink(id);
    expect(await list(), hasLength(1));
    await links.restoreLink(moved);
    saved = await list();
    expect(saved, hasLength(2));
    expect(saved.firstWhere((l) => l.id == id).left, 0.7);
  });

  test('boxes stay on the page when grown or placed at an edge', () {
    final box = boxAround((x: 0.99, y: 0.01), (width: 0.04, height: 0.03));
    expect(box.left, closeTo(0.96, 1e-9));
    expect(box.top, 0);
    final bigger = scaledBox(box, 1.25);
    expect(bigger.width, closeTo(0.05, 1e-9));
    expect(bigger.left + bigger.width, lessThanOrEqualTo(1));
  });

  test('deleting either step deletes the reference', () async {
    await link(4, 2);
    await link(3, 1);
    await steps.deleteStep(await step(2));
    // Steps renumbered: the old 3 taking up 1 stays.
    var saved = await list();
    expect(saved, hasLength(1));
    final n = await numbers();
    expect((n[saved.single.stepId], n[saved.single.fromStepId]), (2, 1));

    await steps.deleteStep(await step(2));
    expect(await list(), isEmpty);
  });

  test(
    'merging: references join the step kept, none takes itself up',
    () async {
      await link(3, 1); // in the step absorbed, kept
      await link(4, 3); // taking up the step absorbed, follows the one kept
      await link(3, 2); // would take up its own step: goes
      await links.setStartsSubassembly((await step(2)).id, true);

      await steps.mergeSteps(await step(2), await step(3));

      final n = await numbers();
      final saved = [
        for (final l in await list()) (n[l.stepId], n[l.fromStepId]),
      ];
      expect(saved, unorderedEquals([(2, 1), (3, 2)]));
      expect((await step(2)).startsSubassembly, isTrue);
    },
  );

  test('merging keeps the box of the first of the two steps', () async {
    await links.setStartsSubassembly((await step(3)).id, true);
    // Step 3 kept, step 2 (first, not apart) absorbed.
    await steps.mergeSteps(await step(3), await step(2));
    expect((await step(2)).startsSubassembly, isFalse);
  });

  test('cutting a step: references in the second part follow it', () async {
    final zone = (await steps.watchSteps(kitId).first)
        .firstWhere((s) => s.step.number == 4)
        .zones
        .single;
    await link(4, 1, left: 0.76); // left part, stays at 4
    await link(4, 2, left: 0.95); // right part, goes to the new 5
    await steps.splitZone(zone, horizontal: false, at: 0.875);

    final n = await numbers();
    final saved = [
      for (final l in await list()) (n[l.stepId], n[l.fromStepId]),
    ];
    expect(saved, unorderedEquals([(4, 1), (5, 2)]));
  });

  test('renumbered steps: a reference no longer before is to check', () async {
    await link(3, 2);
    expect(isOutOfOrder((await list()).single, await numbers()), isFalse);
    await steps.setNumber(await step(2), 4);
    expect(isOutOfOrder((await list()).single, await numbers()), isTrue);
  });

  test('« Sous-ensemble à part » is ticked and unticked', () async {
    final s = await step(3);
    expect(s.startsSubassembly, isFalse);
    await links.setStartsSubassembly(s.id, true);
    expect((await step(3)).startsSubassembly, isTrue);
    await links.setStartsSubassembly(s.id, false);
    expect((await step(3)).startsSubassembly, isFalse);
  });

  test('references and sub-assemblies are Eric’s own steps', () async {
    // Steps proposed by the reading, nothing of Eric's yet.
    await db
        .update(db.stepZones)
        .write(const StepZonesCompanion(isProposed: Value(true)));
    expect(await steps.hasOwnSteps(kitId), isFalse);
    await links.setStartsSubassembly((await step(3)).id, true);
    expect(await steps.hasOwnSteps(kitId), isTrue);
    await links.setStartsSubassembly((await step(3)).id, false);
    await link(3, 1);
    expect(await steps.hasOwnSteps(kitId), isTrue);
  });

  test('the workbench reminds the steps taken up and a step apart', () async {
    await link(4, 2);
    await link(4, 1, left: 0.8);
    await links.setStartsSubassembly((await step(4)).id, true);
    expect(
      stepReminders(
        step: await step(4),
        links: await list(),
        numberOfStep: await numbers(),
      ),
      [
        'Reprend l’étape 1 : avoir le sous-ensemble prêt',
        'Reprend l’étape 2 : avoir le sous-ensemble prêt',
        'Sous-ensemble : ne continue pas l’étape précédente',
      ],
    );
    expect(
      stepReminders(
        step: await step(2),
        links: await list(),
        numberOfStep: await numbers(),
      ),
      isEmpty,
    );
  });

  test('references are exported as step_ref boxes', () async {
    await link(4, 2);
    final boxes = (await kitTraining(db, kitId))[pageId]!.boxes;
    final refs = [
      for (final b in boxes)
        if (b.kind == MarkerKind.stepRef) b,
    ];
    expect(refs, hasLength(1));
    expect(refs.single.source, TrainingSource.stepLink);
    expect(yoloClassNames[MarkerKind.stepRef.index], 'step_ref');
    expect(yoloClassNames.indexOf('subassembly'), 6);
    expect(yoloLabels(refs), startsWith('7 '));
  });

  test(
    '« ↩ 8 » stays inside the step zone, even for a reference on its edge',
    () {
      const zone = Rect.fromLTWH(100, 100, 800, 400);
      const badge = Size(52, 26);
      // Room above: above the top right corner.
      expect(
        linkBadgeOrigin(
          box: const Rect.fromLTWH(300, 300, 40, 40),
          visible: zone,
          badge: badge,
        ),
        const Offset(340, 274),
      );
      // Reference across the top edge (Shelby, step 6): below it.
      expect(
        linkBadgeOrigin(
          box: const Rect.fromLTWH(700, 90, 40, 40),
          visible: zone,
          badge: badge,
        ),
        const Offset(740, 130),
      );
      // At the right edge: on its left.
      expect(
        linkBadgeOrigin(
          box: const Rect.fromLTWH(860, 300, 40, 40),
          visible: zone,
          badge: badge,
        ),
        const Offset(808, 274),
      );
    },
  );
}
