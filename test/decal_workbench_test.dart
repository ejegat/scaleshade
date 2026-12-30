import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/decal_block.dart';
import 'package:scaleshade/features/workbench/step_screen.dart';

/// Brick 10c: decals at the workbench, laid or damaged.
void main() {
  late AppDatabase db;
  late DecalRepository decals;
  late int kitId;
  late int stepId;
  late int markingId;
  late int boxSheet;
  late List<int> pages;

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
      for (var n = 1; n <= 2; n++)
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
    await StepRepository(db).addStep(kitId, pages[0], wholePage);
    await MarkingRepository(db).setPageMarking(kitId, pages[1]);
    stepId = (await StepRepository(db).watchSteps(kitId).first).single.step.id;
    markingId = (await MarkingRepository(
      db,
    ).watchMarkingSteps(kitId).first).single.step.id;
    boxSheet = await decals.boxSheetOf(kitId);
  });
  tearDown(() => db.close());

  Future<int> lay(String number, {int? step, int? page, int? linkTo}) =>
      decals.placeDecal(
        kitId: kitId,
        stepId: step ?? stepId,
        pageId: page ?? pages[0],
        sheetId: boxSheet,
        number: number,
        box: box,
        linkedPlacementId: linkTo,
      );

  Future<PlacedDecal> placed(int id) async =>
      (await decals.watchPlacedDecals(kitId).first).firstWhere(
        (d) => d.id == id,
      );

  test(
    'a decal is laid, damaged, replaced, painted instead, ignored',
    () async {
      final swatch = await PaletteRepository(db)
          .addSwatch(kitId: kitId, manualCode: 'XF-2');
      final other = await db
          .into(db.decalSheets)
          .insert(
            DecalSheetsCompanion.insert(
              origin: DecalSheetOrigin.aftermarket,
              brand: const Value('Cartograf'),
              reference: const Value('48-112'),
              kitId: Value(kitId),
            ),
          );
      final id = await lay('21');
      expect((await placed(id)).done, isFalse);

      await decals.setApplied(id, true);
      expect((await placed(id)).state, DecalState.applied);
      expect((await placed(id)).done, isTrue);

      // Damaged, undecided: still to deal with.
      await decals.setDamaged(id);
      expect((await placed(id)).done, isFalse);

      await decals.setDamaged(
        id,
        outcome: DecalDamageOutcome.replaced,
        replacementSheetId: other,
        replacementNumber: '7',
      );
      var d = await placed(id);
      expect(d.done, isTrue);
      expect(d.replacedBy?.number, '7');
      expect(d.replacedBy?.sheet.id, other);

      await decals.setDamaged(
        id,
        outcome: DecalDamageOutcome.painted,
        swatchIds: [swatch],
      );
      d = await placed(id);
      expect(d.swatchIds, [swatch]);
      expect(d.replacedBy, isNull);
      // The replacement decal, laid nowhere, went.
      expect(
        await (db.select(
          db.decals,
        )..where((x) => x.sheetId.equals(other))).get(),
        isEmpty,
      );

      // Removing it and putting it back keeps its colours.
      final removed = await decals.deletePlacement(id);
      expect(await db.select(db.decalPlacementColours).get(), isEmpty);
      await decals.restore(removed);
      expect((await placed(id)).swatchIds, [swatch]);
      // « Annuler » twice: the colours are not doubled (lot 14).
      await decals.restore(removed);
      expect((await placed(id)).swatchIds, [swatch]);
      expect(await db.select(db.decalPlacementColours).get(), hasLength(1));

      await decals.setDamaged(id, outcome: DecalDamageOutcome.ignored);
      d = await placed(id);
      expect(d.swatchIds, isEmpty);
      expect(d.done, isTrue);

      await decals.setApplied(id, false);
      d = await placed(id);
      expect(d.state, DecalState.todo);
      expect(d.outcome, isNull);
    },
  );

  test('the placed decals follow every change, the first one too', () async {
    final seen = <List<String>>[];
    final sub = decals
        .watchPlacedDecals(kitId)
        .listen((list) => seen.add([for (final d in list) d.number]));
    // Laid at once, before the first read is even answered (lot 14).
    await lay('3');
    await lay('4');
    for (var i = 0; i < 100 && seen.lastOrNull?.length != 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(seen.last, ['3', '4']);
    await sub.cancel();
  });

  test('the workbench shows the decals of the active scheme', () async {
    await lay('3');
    await decals.placeDecal(
      kitId: kitId,
      stepId: stepId,
      pageId: pages[0],
      sheetId: boxSheet,
      number: '14',
      box: box,
      scheme: 'A',
    );
    final all = await decals.watchPlacedDecals(kitId).first;
    expect([for (final d in decalsOfStep(all, stepId, 'B')) d.number], ['3']);
    expect(
      [for (final d in decalsOfStep(all, stepId, 'A')) d.number],
      ['3', '14'],
    );
  });

  Future<void> pumpStep(WidgetTester tester, int id) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: StepScreen(kitId: kitId, stepId: id),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  testWidgets('a decal is ticked, then marked damaged and ignored', (
    tester,
  ) async {
    late int id;
    await tester.runAsync(() async => id = await lay('15'));
    await pumpStep(tester, stepId);
    expect(find.text('0 / 1 posés'), findsOneWidget);
    expect(find.text('Vernis brillant avant les décalques'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('decal-row-$id')));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1 posés'), findsOneWidget);

    await tester.longPress(find.byKey(ValueKey('decal-row-$id')));
    await tester.pumpAndSettle();
    expect(find.text('Décalque 15 abîmé'), findsOneWidget);
    await tester.tap(find.text('Ignorer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ignorer ce décalque'));
    await tester.pumpAndSettle();
    expect(find.textContaining('abîmé → ignoré', findRichText: true), findsOne);
    final row = await tester.runAsync(
      () => (db.select(
        db.decalPlacements,
      )..where((p) => p.id.equals(id))).getSingle(),
    );
    expect(row!.damageOutcome, DecalDamageOutcome.ignored);
  });

  testWidgets('a new colour not kept leaves the palette', (tester) async {
    late int id;
    await tester.runAsync(() async {
      id = await lay('15');
      final palette = PaletteRepository(db);
      for (final scheme in ['A', 'B']) {
        await palette.addSwatch(
          kitId: kitId,
          manualCode: 'KEEP $scheme',
          scheme: scheme,
        );
      }
      await palette.setScheme(kitId, 'A');
    });
    Future<List<(String, String?)>> palette() async => (await tester.runAsync(
      () async => [
        for (final s in await db.select(db.paletteSwatches).get())
          (s.manualCode, s.scheme),
      ],
    ))!;
    await pumpStep(tester, stepId);
    await tester.longPress(find.byKey(ValueKey('decal-row-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peindre à la place'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Nouvelle couleur'));
    await tester.pumpAndSettle();
    // The active scheme or all of them: no other.
    final dialog = find.byType(AlertDialog).last;
    Finder inDialog(String text) =>
        find.descendant(of: dialog, matching: find.text(text));
    expect(inDialog('Tous les schémas'), findsOneWidget);
    expect(inDialog('B'), findsNothing);
    expect(inDialog('Autre'), findsNothing);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      'ZZ-1',
    );
    await tester.pumpAndSettle();
    await tester.tap(inDialog('A'));
    await tester.pumpAndSettle();
    await tester.tap(inDialog('Ajouter'));
    await tester.pumpAndSettle();
    expect(await palette(), contains(('ZZ-1', 'A')));
    // Its choice in the damaged decal dialog.
    expect(find.text('ZZ-1'), findsWidgets);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Décalque 15 abîmé'), findsNothing);
    expect(await palette(), [('KEEP A', 'A'), ('KEEP B', 'B')]);
  });

  testWidgets('the final marking greys the decals laid at a step, and warns '
      'of those left', (tester) async {
    await tester.runAsync(() async {
      final atStep = await lay('14');
      await lay('14', step: markingId, page: pages[1], linkTo: atStep);
      await lay('22', step: markingId, page: pages[1]);
    });
    await pumpStep(tester, markingId);
    expect(
      find.textContaining('Marquage final', findRichText: true),
      findsWidgets,
    );
    // The linked one does not count.
    expect(find.text('0 / 1 posés'), findsOneWidget);
    expect(find.textContaining('à poser ét. 1', findRichText: true), findsOne);

    await tester.tap(find.text('Marquage terminé'));
    await tester.pumpAndSettle();
    expect(find.text('Un décalque à poser'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    final step = await tester.runAsync(
      () => (db.select(
        db.buildSteps,
      )..where((s) => s.id.equals(markingId))).getSingle(),
    );
    expect(step!.isDone, isFalse);
  });
}
