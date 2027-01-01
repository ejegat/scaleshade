import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/core/widgets/nuancier_buttons.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/features/workbench/workbench_screen.dart';

/// Ergonomics lot 17b: the « Séances » view, on the kit of the mockup
/// (docs/specs_seances.md §5, case C).
void main() {
  late AppDatabase db;
  late int kitId, pageId, mark;
  late List<int> ids;

  int id(int number) => ids[number - 1];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final steps = StepRepository(db);
    final placements = PlacementRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Coupé GT',
      manufacturer: 'Revell',
      reference: '1',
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
    for (var i = 0; i < 10; i++) {
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: i / 10,
        width: 1,
        height: 0.1,
      ));
    }
    // Plain reads: a drift stream opened here would stay in the real clock
    // and never refresh the screen.
    ids = [
      for (final s in await (db.select(
        db.buildSteps,
      )..orderBy([(s) => OrderingTerm.asc(s.number)])).get())
        s.id,
    ];
    for (final (step, from) in [
      (2, 1), (5, 2), (5, 3), (5, 4), (8, 5), (8, 6), (8, 7), //
    ]) {
      await StepLinkRepository(db).addLink(
        stepId: id(step),
        fromStepId: id(from),
        pageId: pageId,
        box: (left: 0.5, top: 0.5, width: 0.04, height: 0.03),
      );
    }
    final catalog = await db.select(db.paints).get();
    // White is to buy, the two others are in stock.
    final swatches = <String, int>{};
    for (final code in ['XF-1', 'XF-16', 'X-2']) {
      final paint = catalog.firstWhere((p) => p.code == code);
      swatches[code] = await PaletteRepository(db)
          .addSwatch(kitId: kitId, manualCode: code, manualPaintId: paint.id);
      if (code != 'X-2') {
        await StockRepository(db).addPaintPots(paint.id, closed: 1);
      }
    }
    for (final (step, code, after) in [
      (1, 'XF-16', true),
      (3, 'XF-1', true),
      (4, 'XF-1', true),
      (5, 'XF-1', false),
      (6, 'XF-1', false),
      (7, 'X-2', true),
      (9, 'XF-16', false),
      (10, 'XF-16', false),
    ]) {
      final placement = await placements.addPlacement(
        kitId: kitId,
        stepId: id(step),
        pageId: pageId,
        partReference: 'A$step',
        x: 0.5,
        y: 0.5,
      );
      await placements.addColour(
        placement,
        swatches[code]!,
        paintAfterStepId: after ? id(step) : null,
      );
    }
    mark = await placements.addColourMark(
      stepId: id(8),
      pageId: pageId,
      swatchId: swatches['XF-1']!,
      left: 0.1,
      top: 0.1,
      width: 0.1,
      height: 0.1,
    );
    await (db.update(db.colourMarks)..where((m) => m.id.equals(mark))).write(
      ColourMarksCompanion(paintAfterStepId: Value(id(8))),
    );
  });
  tearDown(() => db.close());

  Future<void> pumpWorkbench(WidgetTester tester, {double scale = 1}) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  Finder inKey(String key, String text) => find.descendant(
    of: find.byKey(Key(key)),
    matching: find.textContaining(text, findRichText: true),
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> paintAll() async {
    for (final c in await db.select(db.placementColours).get()) {
      await PlacementRepository(db).setPainted([c.id], true);
    }
  }

  testWidgets('opens on the sessions, the one in progress chosen', (
    tester,
  ) async {
    await pumpWorkbench(tester);
    expect(tester.takeException(), isNull);
    expect(inKey('session-M1', 'Montage de départ'), findsOneWidget);
    expect(inKey('session-M1', 'étapes 1, 3, 4 et 7'), findsOneWidget);
    expect(inKey('session-M1', 'en cours'), findsOneWidget);
    expect(inKey('session-P1', '3 couleurs, 8 pièces'), findsOneWidget);
    expect(inKey('session-P1', '1 à acheter'), findsOneWidget);
    expect(inKey('session-M2', 'étapes 2, 5, 6 et 8'), findsOneWidget);
    expect(inKey('session-P2', '1 couleur, 1 marque'), findsOneWidget);
    expect(inKey('session-M3', 'étapes 9 et 10'), findsOneWidget);
    // No decals on this kit.
    expect(find.byKey(const Key('session-decals')), findsNothing);
    expect(
      find.textContaining('2 étapes, puis 4 pièces', findRichText: true),
      findsOneWidget,
    );
    // One main action.
    expect(find.byType(SwatchButton), findsOneWidget);
    expect(find.text('Ouvrir l’étape 3'), findsOneWidget);
    expect(find.textContaining('Aucune étape vérifiée'), findsOneWidget);
  });

  testWidgets('steps ticked stay; then on to the painting', (tester) async {
    await pumpWorkbench(tester);
    Finder box(int n) => find.descendant(
      of: find.byKey(Key('session-step-$n')),
      matching: find.byType(Checkbox),
    );
    for (final n in [3, 4, 1]) {
      await tap(tester, box(n));
      expect(tester.widget<Checkbox>(box(n)).value, isTrue, reason: '$n');
    }
    expect(inKey('session-M1', 'étapes 1, 3, 4 et 7'), findsOneWidget);
    expect(find.textContaining('3 sur 4'), findsOneWidget);
    expect(find.text('Ouvrir l’étape 7'), findsOneWidget);
    await tap(tester, box(7));
    expect(inKey('session-M1', 'terminé'), findsOneWidget);
    // Unticked and ticked again.
    await tap(tester, box(7));
    expect(find.text('Ouvrir l’étape 7'), findsOneWidget);
    await tap(tester, box(7));
    await tap(tester, find.text('Passer à Peinture 1'));

    // White is to buy: it stays in its place, aluminium comes first.
    expect(inKey('session-colour-X-2', 'bloque l’étape 8'), findsOneWidget);
    expect(inKey('session-colour-X-2', 'Achats'), findsOneWidget);
    expect(inKey('session-colour-X-2', 'À acheter'), findsOneWidget);
    expect(
      find.textContaining('À prendre en avance', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Commencer par XF-16'), findsOneWidget);
    await tap(tester, find.textContaining('Commencer par XF-16'));
    expect(find.textContaining('Séance XF-16'), findsOneWidget);
  });

  testWidgets('a later session: what it waits for, and a step ready', (
    tester,
  ) async {
    await pumpWorkbench(tester);
    await tap(tester, find.byKey(const Key('session-M2')));
    expect(find.text('Attend Peinture 1.'), findsOneWidget);
    expect(find.byType(SwatchButton), findsNothing);
    expect(find.byType(Checkbox), findsNothing);

    // The blacks are painted, the white is still to buy: 6 is ready.
    await StepRepository(db).setStepsDone([id(1), id(3), id(4), id(7)], true);
    final black = (await db.select(db.paletteSwatches).get()).first.id;
    final colours = await db.select(db.placementColours).get();
    await PlacementRepository(db).setPainted([
      for (final c in colours)
        if (c.swatchId == black) c.id,
    ], true);
    await tester.pumpAndSettle();
    expect(inKey('session-step-6', 'Prêt'), findsOneWidget);
    expect(find.byType(SwatchButton), findsNothing);
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('Attend Peinture 1.'), findsOneWidget);
  });

  testWidgets('a mark without a part is ticked in its colour session', (
    tester,
  ) async {
    await paintAll();
    await StepRepository(db)
        .setStepsDone([for (var n = 1; n <= 8; n++) id(n)], true);
    await pumpWorkbench(tester);
    // Opened again in the middle: no « Montage de départ » any more.
    expect(inKey('session-P1', 'en cours'), findsOneWidget);
    expect(inKey('session-M2', 'étapes 9 et 10'), findsOneWidget);
    await tap(tester, find.textContaining('Commencer par XF-1'));
    await tap(tester, find.text('Sous-ensemble'));
    expect((await db.select(db.colourMarks).getSingle()).isPainted, isTrue);
    await tap(tester, find.text('Annuler'));
    expect((await db.select(db.colourMarks).getSingle()).isPainted, isFalse);
    await tap(tester, find.text('Sous-ensemble'));
    await tap(tester, find.text('Terminer la séance'));
    expect(inKey('session-P1', 'terminée'), findsOneWidget);
    expect(find.text('Passer à Montage 2'), findsOneWidget);
  });

  testWidgets('the tree says each step\'s session and opens it', (
    tester,
  ) async {
    await pumpWorkbench(tester);
    await tap(tester, find.text('Arbre par étape'));
    expect(tester.takeException(), isNull);
    expect(find.text('M3'), findsNWidgets(2));
    expect(find.textContaining('M1'), findsNWidgets(4));
    await tap(tester, find.text('9'));
    await tap(tester, find.text('Séance : Montage 3'));
    expect(find.text('Attend Peinture 2.'), findsOneWidget);
    // Kept while the workbench stays open.
    await tap(tester, find.text('Arbre par étape'));
    await tap(tester, find.text('Liste'));
    expect(find.text('Séances'), findsNothing);
    await tap(tester, find.text('Planning'));
    expect(find.byKey(const Key('planning-band')), findsOneWidget);
  });

  testWidgets('the tree by sessions: links, action, title', (tester) async {
    await pumpWorkbench(tester);
    await tap(tester, find.text('Arbre par séance'));
    expect(tester.takeException(), isNull);
    for (final key in ['M1', 'P1', 'M2', 'P2', 'M3']) {
      expect(find.byKey(Key('tree-$key')), findsOneWidget);
    }
    expect(find.byType(SwatchButton), findsNothing);
    double opacityOf(String text) => tester
        .widget<Opacity>(
          find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
        )
        .opacity;

    await tap(tester, find.text('Étape 5'));
    expect(
      find.text('Attend XF-1 et l’étape 2 · débloque l’étape 8'),
      findsOneWidget,
    );
    expect(find.text('Ouvrir l’étape 5'), findsOneWidget);
    expect(opacityOf('Étape 2'), 1);
    expect(opacityOf('Étape 7'), 0.3);
    // Touched again: nothing chosen.
    await tap(tester, find.text('Étape 5').first);
    expect(opacityOf('Étape 7'), 1);

    // A paint to buy leads to the list, one in stock to its session.
    await tap(tester, find.textContaining('X-2'));
    expect(find.text('Attend l’étape 7 · débloque l’étape 8'), findsOneWidget);
    expect(find.text('Voir la liste d’achats'), findsOneWidget);
    await tap(tester, find.textContaining('XF-16'));
    expect(find.text('Ouvrir la séance XF-16'), findsOneWidget);

    await tap(tester, find.byKey(const Key('tree-M2')));
    expect(find.text('Attend Peinture 1.'), findsOneWidget);
  });

  testWidgets('assemble first: accept, undo, refuse', (tester) async {
    await pumpWorkbench(tester);
    Future<int?> after() async => (await db.select(db.placementColours).get())
        .firstWhere((c) => c.id == 5)
        .paintAfterStepId;
    final offer = find.byKey(const Key('mount-first-6'));
    Future<void> show() => tester.scrollUntilVisible(
      offer,
      80,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('session-content')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await show();
    expect(inKey('mount-first-6', 'La seule pièce de l’étape 6'), findsOne);
    // Still one main action.
    expect(find.byType(SwatchButton), findsOneWidget);
    await tester.ensureVisible(find.text('Monter l’étape 6 d’abord'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Monter l’étape 6 d’abord'));
    expect(inKey('session-M1', 'étapes 1, 3, 4, 6 et 7'), findsOneWidget);
    expect(offer, findsNothing);
    expect(await after(), id(6));
    await tap(tester, find.text('Annuler'));
    expect(inKey('session-M1', 'étapes 1, 3, 4 et 7'), findsOneWidget);
    expect(await after(), isNull);

    await show();
    await tester.ensureVisible(find.text('Garder la peinture avant'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Garder la peinture avant'));
    expect(offer, findsNothing);
    expect(await db.select(db.keptPaintsBefore).get(), hasLength(1));
    await tap(tester, find.text('Annuler'));
    expect(await db.select(db.keptPaintsBefore).get(), isEmpty);
    await show();
    expect(offer, findsOneWidget);
  });

  testWidgets('everything done: the kit can be finished', (tester) async {
    await paintAll();
    await PlacementRepository(db).setMarksPainted([mark], true);
    await StepRepository(db).setStepsDone(ids, true);
    await pumpWorkbench(tester);
    expect(find.text('Tout est monté et peint.'), findsOneWidget);
    await tap(tester, find.text('Marquer la maquette terminée'));
    expect((await db.select(db.kits).getSingle()).status, KitStatus.finished);
  });

  testWidgets('text at 1.3: nothing overflows', (tester) async {
    // The app's own fonts: the test font is twice as wide.
    await tester.runAsync(() async {
      for (final (family, files) in [
        ('Inter', ['Inter-400', 'Inter-500', 'Inter-600']),
        (AppFonts.title, ['SpaceGrotesk-500', 'SpaceGrotesk-600']),
      ]) {
        final loader = FontLoader(family);
        for (final file in files) {
          loader.addFont(
            File('assets/fonts/$file.ttf')
                .readAsBytes()
                .then(ByteData.sublistView),
          );
        }
        await loader.load();
      }
    });
    await pumpWorkbench(tester, scale: 1.3);
    await tester.scrollUntilVisible(
      find.byKey(const Key('mount-first-6')),
      80,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('session-content')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
    for (final key in ['P1', 'M2', 'P2', 'M3']) {
      await tester.scrollUntilVisible(
        find.byKey(Key('session-$key')),
        80,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('sessions-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(tester, find.byKey(Key('session-$key')));
      expect(tester.takeException(), isNull);
    }
    for (final element in find.byType(Checkbox).evaluate()) {
      expect(element.size!.height, greaterThanOrEqualTo(44));
    }
    await tap(tester, find.text('Arbre par séance'));
    await tap(tester, find.text('Étape 5'));
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('Arbre par étape'));
    expect(tester.takeException(), isNull);
  });
}
