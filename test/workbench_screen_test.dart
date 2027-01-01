import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/workbench_screen.dart';

/// Ergonomics lot 10: the workbench opens on the planning; the tree band is
/// dragged sideways without the page moving.
void main() {
  late AppDatabase db;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final steps = StepRepository(db);
    final links = StepLinkRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Shelby Mustang GT350H',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    for (var i = 0; i < 30; i++) {
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: i / 30,
        width: 1,
        height: 1 / 30,
      ));
    }
    final all = await steps.watchSteps(kitId).first;
    int id(int number) =>
        all.firstWhere((s) => s.step.number == number).step.id;
    // 5–6 is a sub-assembly taken up at 7.
    await links.setStartsSubassembly(id(5), true);
    await links.addLink(
      stepId: id(7),
      fromStepId: id(6),
      pageId: pageId,
      box: (left: 0.5, top: 0.2, width: 0.04, height: 0.03),
    );
    // Steps 1 to 19 finished: step 20 is in progress, far on the right.
    await (db.update(db.buildSteps)..where(
          (s) => s.kitId.equals(kitId) & s.number.isSmallerThanValue(20),
        ))
        .write(const BuildStepsCompanion(isDone: Value(true)));
  });
  tearDown(() => db.close());

  Future<void> pumpWorkbench(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: WorkbenchScreen(kitId: kitId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The planning opens on « Séances » (lot 17b).
    await tester.tap(find.text('Arbre par étape'));
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  testWidgets('opens on the planning with the step in progress in view', (
    tester,
  ) async {
    await pumpWorkbench(tester);
    expect(tester.takeException(), isNull);

    for (final tab in ['Planning', 'Par grappe', 'Par couleur', 'Liste']) {
      expect(find.text(tab), findsOneWidget);
    }
    expect(
      find.text('Étape 20 sur 30 · 19 terminées · aucune couleur posée'),
      findsOneWidget,
    );
    expect(find.text('Étape 20'), findsOneWidget);
    expect(find.text('Ouvrir l’étape 20'), findsOneWidget);
    // The sub-assembly says where it is taken up.
    // Long when it fits, « 5–6 → 7 » otherwise (narrow row).
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            RegExp(r'^(Sous-ensemble 5–6 → repris à l’étape 7|5–6 → 7)$')
                .hasMatch(w.text.toPlainText()),
      ),
      findsOneWidget,
    );

    // Step 20 is visible in the band, though the tree is wider.
    final band = tester.getRect(find.byKey(const Key('planning-band')));
    final box = tester.getRect(find.text('20'));
    expect(band.left <= box.left && box.right <= band.right, isTrue);
    // Nothing below the panels: the page itself does not scroll.
    expect(band.bottom, lessThan(560));
  });

  testWidgets('the band is dragged sideways; « Étape en cours » comes back', (
    tester,
  ) async {
    await pumpWorkbench(tester);
    final scrollable = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const Key('planning-tree-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final start = scrollable.position.pixels;
    expect(start, greaterThan(0));
    final tabTop = tester.getTopLeft(find.text('Planning')).dy;
    final bandTop = tester.getTopLeft(find.byKey(const Key('planning-band')));

    // Dragged to the right with the finger: back to the first steps; the
    // page and the tabs stay where they are.
    await tester.drag(
      find.byKey(const Key('planning-band')),
      const Offset(900, 0),
    );
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, lessThan(start));
    expect(tester.getTopLeft(find.text('Planning')).dy, tabTop);
    expect(tester.getTopLeft(find.byKey(const Key('planning-band'))), bandTop);
    expect(find.text('Étape en cours'), findsNothing);

    // Step 3 chosen: its panel, and the way back to the step in progress.
    await tester.tap(find.text('✓ 3'));
    await tester.pumpAndSettle();
    expect(find.text('Étape 3'), findsOneWidget);
    expect(find.text('Ouvrir l’étape 3'), findsOneWidget);
    await tester.tap(find.text('Étape en cours'));
    await tester.pumpAndSettle();
    expect(find.text('Étape 20'), findsOneWidget);
    expect(find.text('Étape en cours'), findsNothing);
    final band = tester.getRect(find.byKey(const Key('planning-band')));
    final box = tester.getRect(find.text('20'));
    expect(band.left <= box.left && box.right <= band.right, isTrue);
  });

  testWidgets('lot 11: « Assemblage seul », « À monter sans attendre »', (
    tester,
  ) async {
    // 22 finished out of order: 23 can be assembled now.
    await tester.runAsync(() async {
      final repository = StepRepository(db);
      final steps = await repository.watchSteps(kitId).first;
      await repository.setDone(
        steps.firstWhere((s) => s.step.number == 22).step.id,
        true,
      );
    });
    await pumpWorkbench(tester);
    expect(tester.takeException(), isNull);

    // Step 20, in progress, nothing placed: ready to mount.
    expect(
      find.text('Prêt à monter : rien à peindre avant de monter'),
      findsOneWidget,
    );
    expect(find.text('À monter sans attendre'), findsOneWidget);
    expect(find.text('Étape 23'), findsOneWidget);
    expect(find.text('rien à peindre'), findsOneWidget);
    expect(find.text('Ouvrir'), findsOneWidget);

    double opacityOf(String box) => tester
        .widget<Opacity>(
          find.ancestor(of: find.text(box), matching: find.byType(Opacity)),
        )
        .opacity;

    // « Voir les 10 étapes sans peinture » turns the filter on: finished
    // steps are dimmed, the others not.
    await tester.tap(find.text('Voir les 10 étapes sans peinture'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Assemblage seul : 10 étapes sans peinture avant montage, '
        'dont 2 prêtes à monter',
      ),
      findsOneWidget,
    );
    expect(opacityOf('✓ 19'), 0.3);
    expect(opacityOf('20'), 1);
    expect(find.text('M1 prêt'), findsNWidgets(2));

    // « Toutes » takes it off; one choice with the colours.
    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Glisser pour parcourir'), findsOneWidget);
    expect(opacityOf('✓ 19'), 1);
    await tester.tap(find.text('Assemblage seul'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Assemblage seul :'), findsOneWidget);
  });

  testWidgets('lot 12: « Bloquées », what each paint unblocks', (tester) async {
    await tester.runAsync(() async {
      final steps = StepRepository(db);
      final all = await steps.watchSteps(kitId).first;
      int id(int number) =>
          all.firstWhere((s) => s.step.number == number).step.id;
      // 22 and 24 finished out of order: 20, 23 and 25 are reachable.
      await steps.setStepsDone([id(22), id(24)], true);
      final paints = (await CatalogRepository(
        db,
      ).watchCatalog().first).take(4).toList();
      final palette = PaletteRepository(db);
      final placements = PlacementRepository(db);
      final pageId = (await db.select(db.manualPages).get()).single.id;
      // Four paints to buy: two at 20, one at 23, one at 25.
      for (final (i, (step, paint)) in [
        (20, paints[0]),
        (20, paints[1]),
        (23, paints[2]),
        (25, paints[3]),
      ].indexed) {
        final swatch = await palette.addSwatch(
          kitId: kitId,
          manualCode: paint.paint.code,
          manualPaintId: paint.paint.id,
        );
        await placements.addPlacement(
          kitId: kitId,
          stepId: id(step),
          pageId: pageId,
          swatchId: swatch,
          partReference: 'A$i',
          x: 0.5,
          y: 0.5,
        );
      }
    });
    await pumpWorkbench(tester);
    expect(tester.takeException(), isNull);

    // Step 20, in progress: blocked, the shopping list at hand.
    expect(find.textContaining('Bloquée : il manque'), findsOneWidget);
    expect(find.text('Voir la liste d’achats'), findsOneWidget);
    // Three paints shown, « et 1 autre » turns the filter on.
    expect(find.textContaining('débloque l’étape 20'), findsOneWidget);
    await tester.tap(find.text('et 1 autre'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Bloquées : 3 étapes attendent un achat'),
      findsOneWidget,
    );
    // « Toutes » takes it off, the tab puts it back.
    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bloquées :'), findsNothing);
    await tester.tap(find.text('Bloquées'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bloquées : 3 étapes'), findsOneWidget);
  });
}
