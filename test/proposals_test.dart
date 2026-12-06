import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/kits/preparation.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/placements/proposals.dart';
import 'package:scaleshade/features/reading/part_codes.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';
import 'package:scaleshade/features/workbench/painted_parts.dart';

CodeMark _mark(
  String code,
  double x,
  double y, {
  String? part,
  bool ambiguous = false,
}) => CodeMark(
  code: code,
  box: (left: x - 0.005, top: y - 0.005, width: 0.01, height: 0.01),
  part: part,
  ambiguous: ambiguous,
);

void main() {
  test('two references as close to a code box: ambiguous', () {
    const box = Rect.fromLTWH(100, 100, 20, 20);
    PartLabel label(String reference, double x, double y) =>
        (reference: reference, box: Rect.fromLTWH(x, y, 30, 14));
    // One right above, one right below: as close.
    var near = partsNextTo(box, [label('B3', 95, 84), label('B4', 95, 122)]);
    expect([for (final n in near) n.label.reference], ['B3', 'B4']);
    expect(near[1].gap - near[0].gap, lessThan(box.height * 0.3));
    // The one below is far: only B3.
    near = partsNextTo(box, [label('B3', 95, 84), label('B4', 95, 160)]);
    expect([for (final n in near) n.label.reference], ['B3']);
  });

  late AppDatabase db;
  late PlacementRepository repo;
  late StepRepository steps;
  late PaletteRepository palette;
  late int kitId;
  late int pageId;
  late int grey;
  late int black;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = PlacementRepository(db);
    steps = StepRepository(db);
    palette = PaletteRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: '24004',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 3,
            imagePath: 'p3.jpg',
          ),
        );
    // Two steps: top and bottom halves of the page.
    await steps.addStep(kitId, pageId, (
      left: 0,
      top: 0,
      width: 1,
      height: 0.5,
    ));
    await steps.addStep(kitId, pageId, (
      left: 0,
      top: 0.5,
      width: 1,
      height: 0.5,
    ));
    grey = await palette.addSwatch(kitId: kitId, manualCode: 'C28');
    black = await palette.addSwatch(kitId: kitId, manualCode: 'C33');
  });
  tearDown(() => db.close());

  Future<List<StepWithZones>> allSteps() => steps.watchSteps(kitId).first;
  Future<List<PlacedSwatch>> all() =>
      repo.watchPlacements(kitId, withProposals: true).first;
  Future<List<PlacedSwatch>> mine() => repo.watchPlacements(kitId).first;

  Future<List<ProposedPlacement>> propose(List<CodeMark> marks) async =>
      proposalsFrom(
        marks: {pageId: marks},
        steps: await allSteps(),
        swatches: await palette.watchSwatches(kitId).first,
        parts: await db.select(db.parts).get(),
      );

  test('codes become proposals on their step, unsure ones marked', () async {
    final list = await propose([
      _mark('C28', 0.2, 0.2, part: 'b12'),
      _mark('C33', 0.3, 0.7, part: 'C4', ambiguous: true),
      _mark('C33', 0.6, 0.8),
      // Not in the palette: left out.
      _mark('C99', 0.5, 0.5, part: 'A1'),
    ]);
    final s = await allSteps();
    expect(list, hasLength(3));
    expect(
      (list[0].stepId, list[0].part, list[0].uncertain),
      (s[0].step.id, 'B12', false),
    );
    expect((list[0].x, list[0].y), (0.2, 0.2));
    expect(list[0].swatchId, grey);
    expect(list[1].swatchId, black);
    expect((list[1].stepId, list[1].uncertain), (s[1].step.id, true));
    expect((list[2].part, list[2].uncertain), (null, true));
  });

  test('with a parts plan, an unknown or unused part is unsure', () async {
    await db
        .into(db.parts)
        .insert(
          PartsCompanion.insert(
            kitId: kitId,
            reference: 'B12',
            sprue: const Value('B'),
            fromPlan: const Value(true),
          ),
        );
    await db
        .into(db.parts)
        .insert(
          PartsCompanion.insert(
            kitId: kitId,
            reference: 'B13',
            sprue: const Value('B'),
            fromPlan: const Value(true),
            isUnused: const Value(true),
          ),
        );
    final list = await propose([
      _mark('C28', 0.2, 0.2, part: 'B12'),
      _mark('C28', 0.3, 0.2, part: 'B13'),
      _mark('C28', 0.4, 0.2, part: 'B14'),
    ]);
    expect([for (final p in list) p.uncertain], [false, true, true]);
  });

  test('proposals stay out of the workbench until validated', () async {
    final list = await propose([
      _mark('C28', 0.2, 0.2, part: 'B12'),
      _mark('C33', 0.6, 0.8),
    ]);
    expect(await repo.replaceProposals(kitId, list), 2);
    expect(await mine(), isEmpty);
    final proposed = await all();
    expect(proposed.every((p) => p.isProposed), isTrue);
    expect(proposed[1].part, isNull);
    expect(proposed[1].partLabel, 'sans pièce');

    // The preparation step is not done while proposals are left.
    var prep = preparationProgress(
      pages: 1,
      swatches: 2,
      rowsToCheck: 0,
      sprues: 1,
      steps: 2,
      proposedSteps: 0,
      placements: 0,
      proposedPlacements: 2,
    );
    expect(prep.done, isNot(contains(PrepStep.placements)));

    await repo.validatePlacements([for (final p in proposed) p.placement.id]);
    final validated = await mine();
    expect(validated, hasLength(2));
    expect(validated.any((p) => p.placement.isUncertain), isFalse);
    prep = preparationProgress(
      pages: 1,
      swatches: 2,
      rowsToCheck: 0,
      sprues: 1,
      steps: 2,
      proposedSteps: 0,
      placements: 2,
    );
    expect(prep.done, contains(PrepStep.placements));

    // A colour validated with no part: its own line, in « Sans pièce ».
    final progress = KitProgress(
      steps: await allSteps(),
      placements: validated,
      swatches: await palette.watchSwatches(kitId).first,
    );
    final painted = PaintedParts(
      progress: progress,
      placements: validated,
      sprues: const [],
      swatches: await palette.watchSwatches(kitId).first,
    );
    expect(
      [for (final g in painted.bySprue) g.title],
      ['Grappe B (non déclarée)', 'Sans pièce'],
    );
    expect(painted.bySprue.last.parts.single.reference, 'Sans pièce · étape 2');
  });

  test('reading again replaces only the unchecked proposals', () async {
    final s = await allSteps();
    // Eric placed C28 on B12 himself.
    await repo.addPlacement(
      kitId: kitId,
      stepId: s[0].step.id,
      pageId: pageId,
      swatchId: grey,
      partReference: 'B12',
      x: 0.25,
      y: 0.25,
    );
    await repo.replaceProposals(
      kitId,
      await propose([
        // Already placed by Eric: left out.
        _mark('C28', 0.2, 0.2, part: 'B12'),
        _mark('C33', 0.3, 0.2, part: 'B14'),
        _mark('C33', 0.4, 0.2, part: 'B15'),
        _mark('C28', 0.6, 0.8, part: 'C2'),
      ]),
    );
    var placed = await all();
    expect([for (final p in placed) p.partLabel], ['B12', 'B14', 'B15', 'C2']);

    // Eric moves B14, changes B15 to B16, validates nothing else.
    final b14 = placed.firstWhere((p) => p.partLabel == 'B14');
    final b15 = placed.firstWhere((p) => p.partLabel == 'B15');
    await repo.movePlacement(b14.placement.id, 0.31, 0.21);
    await repo.updatePlacement(kitId, b15, partReference: 'B16');

    // Read again: only C2 was still a proposal; it goes, B17 comes.
    await repo.replaceProposals(
      kitId,
      await propose([_mark('C28', 0.7, 0.8, part: 'C9')]),
    );
    placed = await all();
    expect(
      {for (final p in placed) p.partLabel: p.isProposed},
      {'B12': false, 'B14': false, 'B16': false, 'C9': true},
    );
    // The parts of removed proposals go with them.
    final parts = {
      for (final p in await db.select(db.parts).get()) p.reference,
    };
    expect(parts, {'B12', 'B14', 'B16', 'C9'});
  });

  test('a proposal removed by mistake comes back as a proposal', () async {
    await repo.replaceProposals(kitId, await propose([_mark('C33', 0.6, 0.8)]));
    final free = (await all()).single;
    await repo.deletePlacement(free);
    expect(await all(), isEmpty);
    await repo.addPlacement(
      kitId: kitId,
      stepId: free.placement.stepId,
      pageId: free.placement.pageId,
      swatchId: free.placement.swatchId,
      partReference: null,
      x: free.placement.x,
      y: free.placement.y,
      proposed: true,
      uncertain: true,
    );
    final back = (await all()).single;
    expect(
      (back.part, back.isProposed, back.placement.isUncertain),
      (null, true, true),
    );
  });
}
