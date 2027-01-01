import 'dart:io';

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
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/palette_screen.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/placements/placement_screen.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/variants/variant_repository.dart';
import 'package:scaleshade/features/variants/variants_screen.dart';
import 'package:scaleshade/core/widgets/nuancier_buttons.dart';
import 'package:scaleshade/features/manual/annotations.dart';
import 'package:scaleshade/features/manual/manual_repository.dart';
import 'package:scaleshade/features/manual/notes.dart';
import 'package:scaleshade/features/workbench/step_screen.dart';
import 'package:scaleshade/features/workbench/workbench_screen.dart';

/// From « Schémas » to the workbench: a variant made, a colour replaced, a
/// part touched up, a decal left out, the variant chosen (brick 9a).
void main() {
  late AppDatabase db;
  late Directory dir;
  late VariantRepository variants;
  late int kitId;
  late int white;

  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final weight in [400, 500, 600]) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await inter.load();
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('scaleshade_');
    db = AppDatabase(NativeDatabase.memory());
    variants = VariantRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Spitfire',
      manufacturer: 'Airfix',
      reference: 'A1',
      scale: '1/72',
      status: KitStatus.inProgress,
    );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'missing.jpg',
          ),
        );
    await StepRepository(db).addStep(kitId, pageId, wholePage);
    final stepId = (await db.select(db.buildSteps).getSingle()).id;
    final palette = PaletteRepository(db);
    white = await palette.addSwatch(kitId: kitId, manualCode: 'ZZ-1');
    await palette.addSwatch(kitId: kitId, manualCode: 'ZZ-2');
    final placements = PlacementRepository(db);
    await placements.addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      partReference: 'B1',
      swatchId: white,
      x: 0.3,
      y: 0.3,
    );
    await placements.addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      partReference: 'B2',
      x: 0.6,
      y: 0.6,
    );
    final decals = DecalRepository(db);
    await decals.placeDecal(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      sheetId: await decals.boxSheetOf(kitId),
      number: '14',
      box: (left: 0.8, top: 0.8, width: 0.05, height: 0.05),
    );
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreProvider.overrideWith((ref) async => PhotoStore(dir)),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: screen),
      ),
    );
    await settle(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    // Lets a notice go: it hides the buttons at the bottom.
    await tester.pump(const Duration(seconds: 7));
    await settle(tester);
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<VariantScreenData> read(WidgetTester tester) async =>
      (await tester.runAsync<VariantScreenData>(() async {
        final data = (await variants.variantsOf(kitId)).single;
        final kit = await db.select(db.kits).getSingle();
        return (
          replaced: data.targets.length,
          retouched: data.placements.length,
          colours: data.placementColours.length,
          hidden: data.hiddenDecals.length,
          active: kit.activeVariantId == data.id,
        );
      }))!;

  testWidgets('made, matched, touched up, then chosen', (tester) async {
    await open(tester, VariantsScreen(kitId: kitId));
    expect(find.text('Schéma actif'), findsOne);
    await tapText(tester, 'Nouvelle variante');
    await tester.enterText(find.byType(TextField), 'Désert');
    await tester.pump();
    await tapText(tester, 'Créer');

    // Correspondance: the first colour becomes a mix.
    expect(find.text('Variante : Désert · Spitfire'), findsOne);
    expect(find.text('inchangée'), findsNWidgets(2));
    await tapText(tester, 'Remplacer la couleur');
    await tapText(tester, 'Code ou mélange');
    await tester.enterText(find.byType(TextField), 'sable');
    await tester.pump();
    await tapText(tester, 'Choisir cette couleur');
    expect(find.text('SABLE'), findsOne);
    expect(find.text('1a'), findsOne);
    expect(find.text('inchangée'), findsOne);

    // Step by step: the bare part takes a colour of the palette.
    await tapText(tester, 'Retoucher étape par étape');
    expect(find.text('Pièce'), findsNothing);
    expect(find.text('Étape'), findsNothing);
    expect(find.text('Toute l’étape après montage'), findsNothing);
    await tapText(tester, 'B2');
    await tester.tap(find.bySemanticsLabel('Couleur 2, ZZ-2'));
    await tester.pump();
    await tapText(tester, 'Valider');
    var data = await read(tester);
    expect((data.replaced, data.retouched, data.colours), (1, 1, 1));
    expect(find.text('retouchée'), findsOne);
    // Put back, then undone.
    await tapText(tester, 'B2');
    await tester.tap(find.text('Rétablir'));
    await settle(tester);
    expect((await read(tester)).retouched, 0);
    await tester.tap(find.text('Annuler'));
    await settle(tester);
    expect((await read(tester)).retouched, 1);

    // A decal left out.
    await tapText(tester, 'Décal');
    await tapText(tester, 'Ne pas poser');
    data = await read(tester);
    expect(data.hidden, 1);
    expect(find.text('Poser'), findsOne);

    await tapText(tester, 'Terminer');
    await tapText(tester, 'Choisir pour la réalisation');
    await tapText(tester, 'Choisir ce schéma');
    expect((await read(tester)).active, isTrue);
    expect(find.textContaining('schéma actif'), findsOne);
  });

  testWidgets('the workbench and the palette follow the active variant', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final v = await variants.create(kitId, 'Désert');
      await variants.replaceColour(v, white, (paintId: null, code: 'sable'));
      await variants.choose(kitId, v);
    });
    await open(tester, WorkbenchScreen(kitId: kitId));
    expect(find.textContaining('schéma « Désert »'), findsOne);
    // « Séances » first (lot 17b), then the tree.
    expect(find.textContaining('SABLE', findRichText: true), findsWidgets);
    expect(find.textContaining('ZZ-1', findRichText: true), findsNothing);
    await tapText(tester, 'Arbre par étape');
    expect(find.text('1a'), findsWidgets);
    expect(find.text('1'), findsWidgets); // the step's number

    await open(tester, PaletteScreen(kitId: kitId));
    expect(find.text('SABLE'), findsOne);
    expect(find.text('ZZ-1'), findsNothing);
    expect(find.text('« Désert », variante de l’original'), findsOne);

    // The original is still what the « Pastilles » tab enters.
    await open(tester, PlacementScreen(kitId: kitId));
    expect(find.textContaining('Vous modifiez l’original'), findsOne);
    expect(find.text('ZZ-1'), findsWidgets);
  });

  testWidgets('one colour becomes two: shared out in one touch per part', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final placed = await db.select(db.placements).get();
      await PlacementRepository(db).addPlacement(
        kitId: kitId,
        stepId: placed.first.stepId,
        pageId: placed.first.pageId,
        partReference: 'B3',
        swatchId: white,
        x: 0.4,
        y: 0.5,
      );
    });
    await open(tester, VariantsScreen(kitId: kitId));
    await tapText(tester, 'Nouvelle variante');
    await tester.enterText(find.byType(TextField), 'Désert');
    await tester.pump();
    await tapText(tester, 'Créer');
    await tapText(tester, 'Remplacer la couleur');
    await tapText(tester, 'Code ou mélange');
    await tester.enterText(find.byType(TextField), 'rouge');
    await tester.pump();
    await tapText(tester, 'Choisir cette couleur');
    await tapText(tester, '+ Ajouter une couleur');
    await tapText(tester, 'Code ou mélange');
    await tester.enterText(find.byType(TextField), 'bleu');
    await tester.pump();
    await tapText(tester, 'Choisir cette couleur');
    expect(find.text('2 à répartir'), findsOne);
    expect(find.byType(SwatchButton), findsOne);

    // The first part comes by itself; one touch, and the next one.
    await tapText(tester, 'Répartir (2)');
    expect(find.text('Pièce B1'), findsOne);
    expect(find.text('2 à répartir'), findsOne);
    await tester.tap(find.text('ROUGE').first);
    await settle(tester);
    expect(find.text('Pièce B3'), findsOne);
    expect(find.text('1 à répartir'), findsOne);
    // Undone: back on it.
    await tester.tap(find.text('Annuler'));
    await settle(tester);
    expect(find.text('Pièce B1'), findsOne);
    await tester.tap(find.text('ROUGE').first);
    await settle(tester);

    // The notes keep the part in view; B3 takes both colours.
    await tapText(tester, 'Notes');
    expect(find.byType(NotesToolbar), findsOne);
    expect(find.text('Pièce B3'), findsOne);
    await tapText(tester, 'Plusieurs couleurs');
    await tapText(tester, 'ROUGE');
    await tapText(tester, 'BLEU');
    await tapText(tester, 'Valider ces couleurs');
    expect(find.text('Tout est réparti.'), findsOne);
    expect(find.textContaining('à répartir'), findsNothing);
    await tapText(tester, 'Terminer');
    expect(find.text('répartie'), findsOne);

    // One colour taken away: its parts say so.
    await tester.pump(const Duration(seconds: 7));
    await tester.tap(find.byTooltip('Actions sur BLEU'));
    await settle(tester);
    await tester.tap(find.text('Retirer'));
    await settle(tester);
    expect(find.text('ROUGE'), findsOne);
    expect((await read(tester)).retouched, 0);
  });

  testWidgets('a variant writes on its own notes', (tester) async {
    late int v;
    final old = encodeStrokes(const [
      Stroke(
        tool: StrokeTool.pen,
        color: 0xFF000000,
        width: 0.003,
        points: [Offset(0.1, 0.1), Offset(0.2, 0.2)],
      ),
    ]);
    await tester.runAsync(() async {
      v = await variants.create(kitId, 'Désert');
      final page = await db.select(db.manualPages).getSingle();
      await ManualRepository(db).saveAnnotations(page.id, old);
    });
    await open(tester, PlacementScreen(kitId: kitId, variantId: v));
    await tapText(tester, 'Notes');
    final layers = tester.widgetList<NotesLayer>(find.byType(NotesLayer));
    expect(layers.map((l) => l.input == null), [true, false]);
    layers.last.input!.onChanged([
      const Stroke(
        tool: StrokeTool.pen,
        color: 0xFFD32F2F,
        width: 0.003,
        points: [Offset(0.5, 0.5), Offset(0.6, 0.6)],
      ),
    ]);
    await settle(tester);
    await tester.runAsync(() async {
      expect(await db.select(db.variantNotes).get(), hasLength(1));
      expect((await db.select(db.manualPages).getSingle()).annotations, old);
      await variants.choose(kitId, v);
    });

    // At the workbench both show, and the pen has the choice.
    final stepId = (await tester.runAsync(
      () => db.select(db.buildSteps).getSingle(),
    ))!.id;
    await open(tester, StepScreen(kitId: kitId, stepId: stepId));
    expect(find.byType(NotesLayer), findsNWidgets(2));
    await tester.tap(find.text('Notes'));
    await settle(tester);
    expect(find.text('Variante'), findsOne);
    await tester.tap(find.text('Original'));
    await settle(tester);
    tester
        .widgetList<NotesLayer>(find.byType(NotesLayer))
        .last
        .input!
        .onChanged(const []);
    await settle(tester);
    await tester.runAsync(() async {
      expect(await db.select(db.variantNotes).get(), hasLength(1));
      expect((await db.select(db.manualPages).getSingle()).annotations, isNull);
    });
  });

  testWidgets('duplicated, compared, opened on a colour', (tester) async {
    await tester.runAsync(() async {
      final v = await variants.create(kitId, 'Désert');
      final grey = (await db.select(db.paletteSwatches).get()).last.id;
      await variants.replaceColour(v, grey, (paintId: null, code: 'sable'));
    });
    await open(tester, VariantsScreen(kitId: kitId));
    await tapText(tester, 'Dupliquer');
    expect(find.text('Désert (copie)'), findsOne);
    await tester.enterText(find.byType(TextField), 'Nuit');
    await tester.pump();
    await tapText(tester, 'Dupliquer');
    expect(find.text('« Nuit » créée'), findsOne);
    expect(find.textContaining('1 couleur remplacée'), findsNWidgets(2));

    await tapText(tester, 'Comparaison');
    expect(find.text('Nouvelle variante'), findsNothing);
    expect(find.text('inchangée'), findsNWidgets(2));
    expect(find.text('SABLE'), findsNWidgets(2));
    expect(find.text('Boîte'), findsNWidgets(3));
    await tester.tap(find.text('SABLE').last);
    await settle(tester);
    expect(find.text('Variante : Nuit · Spitfire'), findsOne);
    expect(find.text('Changer la couleur'), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a fifth variant is refused', (tester) async {
    await tester.runAsync(() async {
      for (final name in ['1', '2', '3', '4']) {
        await variants.create(kitId, 'V$name');
      }
    });
    await open(tester, VariantsScreen(kitId: kitId));
    expect(find.text('4 variantes au plus : supprime-en une'), findsOne);
    await tapText(tester, 'Nouvelle variante');
    expect(find.text('Créer'), findsNothing);
    await tester.tap(find.text('Supprimer').first);
    await settle(tester);
    expect(find.text('4 variantes au plus : supprime-en une'), findsNothing);
    await tester.tap(find.text('Annuler'));
    await settle(tester);
    expect(find.text('V1'), findsOne);
  });
}

typedef VariantScreenData = ({
  int replaced,
  int retouched,
  int colours,
  int hidden,
  bool active,
});
