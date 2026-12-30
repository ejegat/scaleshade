import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/manual/notes.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/placements/placement_screen.dart';
import 'package:scaleshade/features/placements/step_page_view.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

/// The guided entry, one tool after the other: what each touch lays on the
/// page, moves, removes and says (lot 16, written before the split).
void main() {
  late AppDatabase db;
  late Directory dir;
  late PlacementRepository placements;
  late int kitId;
  late List<int> pages;
  late List<int> steps;
  late int black;

  setUpAll(() async {
    // The app's font: the test font, twice as wide, does not fit the panel.
    final inter = FontLoader('Inter');
    for (final weight in [400, 500, 600]) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await inter.load();
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('scaleshade_');
    db = AppDatabase(NativeDatabase.memory());
    placements = PlacementRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Shelby',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    pages = [
      for (var n = 1; n <= 4; n++)
        await db
            .into(db.manualPages)
            .insert(
              ManualPagesCompanion.insert(
                kitId: kitId,
                pageNumber: n,
                imagePath: 'missing$n.jpg',
                imageWidth: const Value(1000),
                imageHeight: const Value(1000),
              ),
            ),
    ];
    for (final page in pages.take(3)) {
      await StepRepository(db).addStep(kitId, page, wholePage);
    }
    await MarkingRepository(db).setPageMarking(kitId, pages[3]);
    steps = [
      for (final s in await StepRepository(db).watchSteps(kitId).first)
        s.step.id,
    ];
    final parts = PartsRepository(db);
    await parts.setNumbering(kitId, PartNumbering.plain);
    await parts.setPlainCount(kitId, 5);
    black = await PaletteRepository(db)
        .addSwatch(kitId: kitId, manualCode: 'ZZ-1');
    await PaletteRepository(db).addSwatch(kitId: kitId, manualCode: 'ZZ-2');
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  /// Lets the file reads (printed markers looked for) answer, then redraws.
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreProvider.overrideWith((ref) async => PhotoStore(dir)),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: PlacementScreen(kitId: kitId),
        ),
      ),
    );
    await settle(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text));

  /// Touches the page at [x], [y], fractions of the page.
  Future<void> touch(WidgetTester tester, double x, double y) async {
    final page = tester.getRect(
      find.descendant(
        of: find.byType(StepPageView),
        matching: find.byType(Image),
      ),
    );
    await tester.tapAt(
      Offset(page.left + x * page.width, page.top + y * page.height),
    );
    await settle(tester);
  }

  /// A database read in the real time zone.
  Future<T> read<T>(WidgetTester tester, Future<T> Function() query) async =>
      (await tester.runAsync<List<T>>(() async => [await query()]))!.single;

  Future<List<ColourMark>> marks(WidgetTester tester) =>
      read(tester, () => db.select(db.colourMarks).get());
  Future<List<PlacedPart>> placed(WidgetTester tester) =>
      read(tester, () => placements.watchPlacedParts(kitId).first);
  Future<List<StepLink>> links(WidgetTester tester) =>
      read(tester, () => StepLinkRepository(db).watchLinks(kitId).first);
  Future<List<PlacedDecal>> decals(WidgetTester tester) =>
      read(tester, () => DecalRepository(db).watchPlacedDecals(kitId).first);

  testWidgets('Peinture: marks laid, moved, sized, timed, removed', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('Choisissez une couleur à droite'), findsOne);
    await touch(tester, 0.5, 0.5);
    expect(find.textContaining('Choisissez d’abord une couleur'), findsOne);
    expect(await marks(tester), isEmpty);

    await tapText(tester, 'ZZ-1');
    expect(
      find.text(
        'Touchez chaque repère de la couleur 1 (ZZ-1) imprimé dans l’étape.',
      ),
      findsOne,
    );
    await touch(tester, 0.5, 0.5);
    var mark = (await marks(tester)).single;
    expect(
      (mark.swatchId, mark.stepId, mark.pageId),
      (black, steps[0], pages[0]),
    );
    expect(mark.left + mark.width / 2, closeTo(0.5, 0.001));
    expect(
      find.text(
        'Cette étape : 0 pièce, 1 repère · 1 repère sans pièce, à vérifier',
      ),
      findsOne,
    );
    expect(
      find.textContaining('1 repère sans pièce', findRichText: true),
      findsOne,
    );

    await touch(tester, 0.5, 0.5);
    expect(find.text('Repère de la couleur 1 (ZZ-1)'), findsOne);
    await tapText(tester, 'Déplacer le repère');
    expect(
      find.text('Touchez le nouvel emplacement du repère de la couleur 1.'),
      findsOne,
    );
    await touch(tester, 0.3, 0.7);
    mark = (await marks(tester)).single;
    expect(mark.left + mark.width / 2, closeTo(0.3, 0.001));
    expect(mark.top + mark.height / 2, closeTo(0.7, 0.001));

    await touch(tester, 0.3, 0.7);
    await tapText(tester, 'Agrandir le cadre');
    final wider = (await marks(tester)).single;
    expect(wider.width, closeTo(mark.width * 1.25, 0.0001));

    await touch(tester, 0.3, 0.7);
    await tapText(tester, 'Peindre après montage…');
    await tapText(tester, 'Après l’étape 2');
    expect((await marks(tester)).single.paintAfterStepId, steps[1]);

    // From the step's list, whatever the tool.
    await tapText(tester, 'Pièce');
    await tapText(tester, 'Repère sans pièce');
    await tapText(tester, 'Changer la couleur');
    await tapText(tester, 'ZZ-2');
    expect((await marks(tester)).single.swatchId, isNot(black));

    await tapText(tester, 'Repère sans pièce');
    await tapText(tester, 'Retirer le repère');
    expect(await marks(tester), isEmpty);
    await tapText(tester, 'Annuler');
    expect(await marks(tester), hasLength(1));
  });

  testWidgets('Pièce: typed, placed, coloured, moved, removed and back', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, 'Pièce');
    await touch(tester, 0.5, 0.5);
    expect(
      find.textContaining('Tapez d’abord le numéro de la pièce'),
      findsOne,
    );

    await tap(tester, find.byKey(const ValueKey('keypad-3')));
    expect(find.text('Touchez le repère imprimé de la pièce 3.'), findsOne);
    await touch(tester, 0.5, 0.5);
    await tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('ZZ-1'),
      ),
    );
    await tapText(tester, 'Valider');
    var part = (await placed(tester)).single;
    expect((part.partLabel, part.placement.stepId), ('3', steps[0]));
    expect([for (final c in part.colours) c.swatchId], [black]);
    expect(find.textContaining('Repère imprimé de 3 introuvable'), findsOne);
    // The pad is empty again, ready for the next part.
    expect(find.textContaining('Tapez le numéro de la pièce'), findsOne);

    // The same part printed elsewhere in the step: another reference.
    await tap(tester, find.byKey(const ValueKey('keypad-3')));
    await touch(tester, 0.2, 0.2);
    part = (await placed(tester)).single;
    expect(part.labels, hasLength(1));

    await tapText(tester, 'Toute l’étape après montage');
    expect(
      (await placed(tester)).single.colours.single.paintAfterStepId,
      steps[0],
    );
    expect(find.text('Toute l’étape avant montage'), findsOne);

    // Touched in the list: moved.
    final entry = find.descendant(
      of: find.byType(ListView),
      matching: find.text('après montage'),
    );
    await tap(tester, entry);
    await tapText(tester, 'Déplacer');
    expect(find.text('Touchez le nouvel emplacement de la pièce 3.'), findsOne);
    await touch(tester, 0.7, 0.3);
    part = (await placed(tester)).single;
    expect(part.placement.x, closeTo(0.7, 0.001));
    expect(part.placement.y, closeTo(0.3, 0.001));

    await tap(tester, entry);
    await tapText(tester, 'Retirer la pièce');
    expect(await placed(tester), isEmpty);
    await tapText(tester, 'Annuler');
    final back = (await placed(tester)).single;
    expect((back.partLabel, back.labels.length), ('3', 1));
    expect(back.colours.single.paintAfterStepId, steps[0]);
  });

  testWidgets('Pièce: one not declared is added after a question', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, 'Pièce');
    await tap(tester, find.byKey(const ValueKey('keypad-9')));
    expect(find.text('non déclarée'), findsOne);
    await touch(tester, 0.5, 0.5);
    expect(find.text('9 n’est pas déclarée'), findsOne);
    await tapText(tester, 'Ajouter 9');
    await tapText(tester, 'Aucune');
    final part = (await placed(tester)).single;
    expect((part.partLabel, part.colours.length), ('9', 0));
    expect(find.text('sans peinture'), findsOne);
  });

  testWidgets('Étape: references laid, refused, moved, removed', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, 'Étape');
    expect(find.text('L’étape 1 ne reprend aucune étape.'), findsOne);
    await tap(tester, find.byTooltip('Étape suivante'));
    await tap(tester, find.byTooltip('Étape suivante'));
    expect(find.text('étapes 1 à 2'), findsOne);

    await tap(tester, find.byKey(const ValueKey('keypad-3')));
    await touch(tester, 0.5, 0.5);
    expect(await links(tester), isEmpty);
    expect(find.byType(SnackBar), findsOne);

    await tap(tester, find.byKey(const ValueKey('keypad-C')));
    await tap(tester, find.byKey(const ValueKey('keypad-1')));
    expect(
      find.text('Touchez le renvoi imprimé de l’étape 1 sur la page.'),
      findsOne,
    );
    await touch(tester, 0.5, 0.5);
    var link = (await links(tester)).single;
    expect((link.stepId, link.fromStepId), (steps[2], steps[0]));
    // The number stays: a second reference is possible.
    expect(find.textContaining('Un second renvoi est possible'), findsOne);

    await touch(tester, 0.5, 0.5);
    expect(find.text('Renvoi ↩ 1'), findsOne);
    await tapText(tester, 'Déplacer le renvoi');
    expect(find.text('Touchez le nouvel emplacement du renvoi ↩ 1.'), findsOne);
    await touch(tester, 0.3, 0.7);
    link = (await links(tester)).single;
    expect(link.left + link.width / 2, closeTo(0.3, 0.001));

    await tapText(tester, 'Sous-ensemble à part');
    final step = await read(
      tester,
      () => (db.select(
        db.buildSteps,
      )..where((s) => s.id.equals(steps[2]))).getSingle(),
    );
    expect(step.startsSubassembly, isTrue);

    await tapText(tester, 'Retirer');
    expect(await links(tester), isEmpty);
    await tapText(tester, 'Annuler');
    expect(await links(tester), hasLength(1));

    // The line of the reference leads to the step taken up.
    await tapText(tester, 'Reprend l’étape 1');
    expect(find.text('L’étape 1 ne reprend aucune étape.'), findsOne);
  });

  testWidgets('Décal: laid at a step, linked on the marking page', (
    tester,
  ) async {
    await open(tester);
    await tapText(tester, 'Décal');
    await touch(tester, 0.5, 0.5);
    expect(
      find.textContaining('Tapez d’abord le numéro du décalque'),
      findsOne,
    );
    await tap(tester, find.byKey(const ValueKey('decal-key-7')));
    expect(find.text('nouveau sur la planche'), findsOne);
    expect(
      find.text(
        'Touchez le repère imprimé du décalque 7 (planche Boîte, tous schémas).',
      ),
      findsOne,
    );
    await touch(tester, 0.5, 0.5);
    var decal = (await decals(tester)).single;
    expect((decal.number, decal.placement.stepId), ('7', steps[0]));

    await touch(tester, 0.5, 0.5);
    await tapText(tester, 'Déplacer le repère');
    expect(find.text('Touchez le nouvel emplacement du décalque 7.'), findsOne);
    await touch(tester, 0.3, 0.7);
    decal = (await decals(tester)).single;
    expect(decal.box.left + decal.box.width / 2, closeTo(0.3, 0.001));

    // The marking page: its tools, and the decal linked to its step.
    for (var i = 0; i < 3; i++) {
      await tap(tester, find.byTooltip('Étape suivante'));
    }
    expect(find.text('Page de marquage'), findsOne);
    expect(find.text('Peinture'), findsNothing);
    await tap(tester, find.byKey(const ValueKey('decal-key-7')));
    expect(find.text('posé ét. 1'), findsOne);
    await touch(tester, 0.5, 0.5);
    await tapText(tester, 'Relier à l’étape 1');
    final all = await decals(tester);
    expect(all.last.linkedTo, decal.id);
    expect(find.text('Reliés à une étape'), findsOne);
    expect(
      find.text('Rien à poser au marquage final pour l’instant.'),
      findsOne,
    );

    await tapText(tester, 'Retirer');
    expect(await decals(tester), hasLength(1));
    await tapText(tester, 'Annuler');
    expect((await decals(tester)).last.linkedTo, decal.id);
  });

  testWidgets('Notes: the bar shows, a touch lays nothing', (tester) async {
    await open(tester);
    await tapText(tester, 'ZZ-1');
    expect(find.byType(NotesToolbar), findsNothing);
    await tapText(tester, 'Notes');
    expect(find.byType(NotesToolbar), findsOne);
    expect(find.text('Couleurs de la notice'), findsOne);
    expect(
      find.text('Le stylet écrit sur la page. Le doigt déplace et zoome.'),
      findsOne,
    );
    await touch(tester, 0.5, 0.5);
    expect(await marks(tester), isEmpty);

    // A stroke of the stylus is kept, then taken back.
    final centre = tester.getCenter(find.byType(StepPageView));
    final pen = await tester.startGesture(
      centre,
      kind: PointerDeviceKind.stylus,
    );
    await pen.moveBy(const Offset(60, 20));
    await pen.moveBy(const Offset(60, 20));
    await pen.up();
    await settle(tester);
    Future<int> strokes() async =>
        tester.widget<StepPageView>(find.byType(StepPageView)).strokes.length;
    expect(await strokes(), 1);
    tester.widget<NotesToolbar>(find.byType(NotesToolbar)).onUndo!();
    await settle(tester);
    expect(await strokes(), 0);
  });

  testWidgets('a move and the numbers typed end with the step', (tester) async {
    await open(tester);
    await tapText(tester, 'ZZ-1');
    await touch(tester, 0.5, 0.5);
    await touch(tester, 0.5, 0.5);
    await tapText(tester, 'Déplacer le repère');
    // Another tool: the move is given up.
    await tapText(tester, 'Pièce');
    expect(find.textContaining('nouvel emplacement'), findsNothing);
    await tap(tester, find.byKey(const ValueKey('keypad-3')));
    await tapText(tester, 'Étape vérifiée');
    expect(find.text('Étape 1 vérifiée'), findsOne);
    expect(find.text('Étapes vérifiées : 1 sur 4'), findsOne);
    // On to step 2, the pad empty; the colour stays chosen.
    expect(find.textContaining('Tapez le numéro de la pièce'), findsOne);
    await tapText(tester, 'Peinture');
    await touch(tester, 0.4, 0.4);
    expect((await marks(tester)).last.stepId, steps[1]);

    await tap(tester, find.byTooltip('Étape précédente'));
    expect(find.text('✓ Vérifiée'), findsOne);
    // The notice over the button goes away by itself.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    await tapText(tester, 'Reprendre l’étape');
    expect(find.text('Étapes vérifiées : 0 sur 4'), findsOne);
  });
}
