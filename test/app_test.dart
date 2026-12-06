import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/app.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/features/manual/annotations.dart';
import 'package:scaleshade/features/manual/manual_screen.dart';
import 'package:scaleshade/features/manual/page_canvas.dart';
import 'package:scaleshade/features/palette/palette_screen.dart';
import 'package:scaleshade/features/placements/step_page_view.dart';
import 'package:scaleshade/features/steps/zone_editor.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> disposeApp(WidgetTester tester) async {
    // Unmount so drift stream queries are cancelled before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          // No platform folders in tests.
          photoStoreProvider.overrideWith(
            (ref) async => PhotoStore(Directory.systemTemp),
          ),
        ],
        child: const ScaleShadeApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Runs even when the test fails, so the suite never hangs.
    addTearDown(() => disposeApp(tester));
  }

  testWidgets('rail shows the four sections and opens Kits first', (
    tester,
  ) async {
    await pumpApp(tester);

    for (final label in ['Maquettes', 'Stock', 'Achats', 'Catalogue']) {
      expect(find.widgetWithText(NavigationRail, label), findsOneWidget);
    }
    expect(
      find.text(
        '0 en cours · 0 en préparation · 0 dans le stock de boîtes · '
        '0 terminée',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a new kit joins the box stash and a second one warns', (
    tester,
  ) async {
    await pumpApp(tester);

    Future<void> fillKit() async {
      await tester.tap(find.text('Maquette'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tamiya').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Référence'),
        '61119',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom'),
        'Spitfire Mk.I',
      );
      await tester.tap(find.text('1/48'));
      await tester.pumpAndSettle();
    }

    await fillKit();
    expect(find.text('Pas commencée · stock de boîtes'), findsOneWidget);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        '0 en cours · 0 en préparation · 1 dans le stock de boîtes · '
        '0 terminée',
      ),
      findsOneWidget,
    );
    expect(find.text('Spitfire Mk.I'), findsOneWidget);

    // Same reference again: the duplicate alert shows up while typing.
    await fillKit();
    expect(
      find.text(
        'Cette référence est déjà dans votre stock de boîtes (1 exemplaire).',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Enregistrer et ouvrir la boîte'));
    await tester.pumpAndSettle();

    // Opening the box puts the kit in preparation and goes to its manual,
    // empty for now.
    expect(find.text('2 Notice'), findsOneWidget);
    expect(find.text('0 page'), findsOneWidget);
    // The next step of the preparation is on this screen.
    expect(
      find.textContaining('Sur cet écran', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Continuer'), findsNothing);
    expect(find.text('Préparer la maquette'), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '0 en cours · 1 en préparation · 1 dans le stock de boîtes · '
        '0 terminée',
      ),
      findsOneWidget,
    );

    // A kit of the box stash (listed after the one in preparation) is
    // prepared from its manual.
    await tester.tap(find.text('Spitfire Mk.I').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Préparer la maquette'));
    await tester.pumpAndSettle();
    expect(find.text('Préparer la maquette'), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '0 en cours · 2 en préparation · 0 dans le stock de boîtes · '
        '0 terminée',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('palette: a colour is compared with the stock and bought', (
    tester,
  ) async {
    await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Zero',
            manufacturer: 'Tamiya',
            reference: '61016',
            scale: '1/48',
          ),
        );
    final xf1 = await (db.select(
      db.paints,
    )..where((p) => p.code.equals('XF-1'))).getSingle();
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            paintId: Value(xf1.id),
            closedCount: const Value(1),
          ),
        );
    await pumpApp(tester);
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 Palette et bilan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucune couleur pour'), findsOneWidget);

    Future<void> addColour(String code) async {
      await tester.tap(find.text('+ Ajouter une couleur'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Code de la notice'),
        code,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
    }

    await addColour('xf1');
    expect(find.text('Tamiya XF-1 Flat Black · 1 pot fermé'), findsOneWidget);
    expect(find.text('En stock'), findsWidgets);

    await addColour('XF-64');
    expect(find.text('À acheter : Tamiya XF-64 Red Brown'), findsOneWidget);
    expect(find.text('Manquante'), findsWidgets);

    await tester.tap(find.text('Ajouter à la liste d’achats'));
    await tester.pumpAndSettle();
    expect(find.text('Déjà dans la liste d’achats'), findsOneWidget);
    final items = await db.select(db.shoppingItems).get();
    expect(items.single.origin, ShoppingOrigin.review);

    // Back to the manual through the header tabs.
    await tester.ensureVisible(find.text('2 Notice'));
    await tester.tap(find.text('2 Notice'));
    await tester.pumpAndSettle();
    expect(find.byType(ManualScreen), findsOneWidget);
    expect(find.byType(PaletteScreen), findsNothing);
  });

  testWidgets('a colour is placed on a part of a step', (tester) async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Zero',
            manufacturer: 'Tamiya',
            reference: '61016',
            scale: '1/48',
          ),
        );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'manual_pages/missing.jpg',
            imageWidth: const Value(1000),
            imageHeight: const Value(1400),
          ),
        );
    final stepId = await db
        .into(db.buildSteps)
        .insert(BuildStepsCompanion.insert(kitId: kitId, number: 1));
    await db
        .into(db.stepZones)
        .insert(
          StepZonesCompanion.insert(
            stepId: stepId,
            pageId: pageId,
            left: 0.1,
            top: 0.1,
            width: 0.8,
            height: 0.4,
          ),
        );
    await db
        .into(db.paletteSwatches)
        .insert(
          PaletteSwatchesCompanion.insert(
            kitId: kitId,
            number: 1,
            manualCode: 'XF-62',
          ),
        );
    await db
        .into(db.sprues)
        .insert(SpruesCompanion.insert(kitId: kitId, name: 'B', partCount: 14));

    await pumpApp(tester);
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6 Pastilles'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune couleur posée sur cette étape.'), findsOneWidget);

    await tester.tap(find.widgetWithText(InkWell, 'XF-62'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StepPageView));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B12'));
    await tester.pumpAndSettle();

    final placement = await db.select(db.placements).getSingle();
    expect(placement.stepId, stepId);
    // The tap in the middle of the zone is in the middle of the zone on the
    // page.
    expect(placement.x, closeTo(0.5, 0.02));
    expect(placement.y, closeTo(0.3, 0.02));
    expect(
      find.text('À peindre avant cette étape : B12 en couleur 1 (XF-62).'),
      findsOneWidget,
    );
  });

  testWidgets('resume, arrival on a step, tick and finish it', (tester) async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Zero',
            manufacturer: 'Tamiya',
            reference: '61016',
            scale: '1/48',
            status: const Value(KitStatus.inProgress),
          ),
        );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'manual_pages/missing.jpg',
          ),
        );
    final stepIds = <int>[];
    for (var n = 1; n <= 2; n++) {
      final id = await db
          .into(db.buildSteps)
          .insert(BuildStepsCompanion.insert(kitId: kitId, number: n));
      stepIds.add(id);
      await db
          .into(db.stepZones)
          .insert(
            StepZonesCompanion.insert(
              stepId: id,
              pageId: pageId,
              left: 0,
              top: (n - 1) / 2,
              width: 1,
              height: 0.5,
            ),
          );
    }
    final swatchId = await db
        .into(db.paletteSwatches)
        .insert(
          PaletteSwatchesCompanion.insert(
            kitId: kitId,
            number: 1,
            manualCode: 'XF-62',
          ),
        );
    for (final (part, step) in [('C8', 0), ('C9', 0), ('D4', 1)]) {
      final partId = await db
          .into(db.parts)
          .insert(
            PartsCompanion.insert(
              kitId: kitId,
              reference: part,
              sprue: Value(part[0]),
            ),
          );
      await db
          .into(db.placements)
          .insert(
            PlacementsCompanion.insert(
              stepId: stepIds[step],
              partId: Value(partId),
              swatchId: swatchId,
              pageId: pageId,
              x: 0.5,
              y: 0.2 + step / 2,
            ),
          );
    }

    await pumpApp(tester);
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    // A kit in progress opens on its resume screen.
    expect(find.text('Bloquant pour l’étape 1'), findsOneWidget);
    expect(find.text('C8 et C9 à peindre en XF-62'), findsOneWidget);
    expect(
      find.text('1 autre pièce en XF-62 dans l’étape 2 : D4'),
      findsOneWidget,
    );

    await tester.tap(find.text('Ouvrir l’étape 1'));
    await tester.pumpAndSettle();
    expect(
      find.text('2 couleurs ne sont pas marquées peintes'),
      findsOneWidget,
    );
    await tester.tap(find.text('Elle est peinte').first);
    await tester.tap(find.text('À peindre').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('1 sur 2 peintes'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    expect(find.text('2 sur 2 peintes'), findsOneWidget);

    await tester.tap(find.text('Étape terminée'));
    await tester.pumpAndSettle();
    // Arrival on step 2: D4 is not painted.
    expect(find.text('Avant de commencer l’étape 2'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('0 sur 1 peinte'), findsOneWidget);

    final steps = await db.select(db.buildSteps).get();
    expect(steps.map((s) => s.isDone), [true, false]);

    // Screen 8 from the step: D4 blocks step 2; tick it from the list.
    await tester.tap(find.text('Pièces peintes'));
    await tester.pumpAndSettle();
    expect(find.text('Grappe C (non déclarée)'), findsOneWidget);
    expect(find.text('D4 · étape 2'), findsOneWidget);
    await tester.tap(find.text('Par couleur'));
    await tester.pumpAndSettle();
    expect(find.text('2 sur 3 peintes'), findsOneWidget);
    await tester.tap(find.text('Liste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('D4'));
    await tester.pumpAndSettle();
    expect(find.text('Pièce D4'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final painted = await db.select(db.placements).get();
    expect(painted.every((p) => p.isPainted), isTrue);

    await tester.tap(find.text('Retour à l’étape'));
    await tester.pumpAndSettle();
    expect(find.text('1 sur 1 peinte'), findsOneWidget);
  });

  testWidgets('a stylus stroke on a manual page is saved', (tester) async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Zero',
            manufacturer: 'Tamiya',
            reference: '61016',
            scale: '1/48',
          ),
        );
    // The image file does not exist: the page shows a placeholder, which is
    // enough to draw on.
    await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'manual_pages/missing.jpg',
            imageWidth: const Value(1000),
            imageHeight: const Value(1400),
          ),
        );
    await pumpApp(tester);
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1 / 1'), findsOneWidget);

    final page = tester.getCenter(find.byType(PageCanvas));
    final stylus = await tester.startGesture(
      page,
      kind: PointerDeviceKind.stylus,
    );
    for (var i = 0; i < 5; i++) {
      await stylus.moveBy(const Offset(20, 10));
      await tester.pump();
    }
    await stylus.up();
    await tester.pumpAndSettle();

    final saved = await db.select(db.manualPages).getSingle();
    expect(decodeStrokes(saved.annotations), hasLength(1));

    // A finger does not draw unless "Dessiner au doigt" is on.
    await tester.dragFrom(page, const Offset(50, 50));
    await tester.pumpAndSettle();
    final after = await db.select(db.manualPages).getSingle();
    expect(decodeStrokes(after.annotations), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a step zone is drawn on the cutting screen', (tester) async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Zero',
            manufacturer: '',
            reference: '',
            scale: '',
          ),
        );
    await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'manual_pages/missing.jpg',
            imageWidth: const Value(1000),
            imageHeight: const Value(1400),
          ),
        );
    await pumpApp(tester);
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    // The Notice tab leads on to the colours; the steps have their tab.
    expect(find.text('Découper les étapes'), findsNothing);
    expect(find.text('Suivant : Couleurs'), findsOneWidget);
    await tester.ensureVisible(find.text('5 Étapes'));
    await tester.tap(find.text('5 Étapes'));
    await tester.pumpAndSettle();

    final page = tester.getCenter(find.byType(ZoneEditor));
    await tester.dragFrom(
      page - const Offset(100, 100),
      const Offset(200, 150),
      kind: PointerDeviceKind.stylus,
    );
    await tester.pumpAndSettle();

    expect(find.text('Étape 1'), findsNWidgets(2)); // On the page and listed.
    expect(find.text('1 étape'), findsOneWidget);
    expect(await db.select(db.stepZones).get(), hasLength(1));

    // "Toute la page" adds a step covering the whole page.
    await tester.tap(find.text('Toute la page'));
    await tester.pumpAndSettle();
    expect(find.text('2 étapes'), findsOneWidget);
    final whole = (await db.select(db.stepZones).get()).last;
    expect((whole.left, whole.top, whole.width, whole.height), (0, 0, 1, 1));

    // The zoom buttons change the zoom and fit the page back.
    await tester.tap(find.byTooltip('Zoomer'));
    await tester.pumpAndSettle();
    expect(find.text('150 %'), findsOneWidget);
    await tester.tap(find.text('Ajuster'));
    await tester.pumpAndSettle();
    expect(find.text('100 %'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sprue is drawn on the parts plan and named', (tester) async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Shelby',
            manufacturer: 'Revell',
            reference: '07242',
            scale: '1/24',
          ),
        );
    for (final n in [1, 2]) {
      await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: n,
              imagePath: 'manual_pages/missing.jpg',
              imageWidth: const Value(1000),
              imageHeight: const Value(1400),
            ),
          );
    }
    await pumpApp(tester);
    await tester.tap(find.text('Shelby'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('4 Grappes'));
    await tester.tap(find.text('4 Grappes'));
    await tester.pumpAndSettle();

    // No plan yet: the page is chosen first.
    expect(find.text('Plan des pièces'), findsOneWidget);
    await tester.tap(find.text('Page 2'));
    await tester.pumpAndSettle();
    expect(find.text('Plan des pièces · page 2'), findsOneWidget);

    // A rectangle drawn on the plan declares a sprue, named by Eric.
    final page = tester.getCenter(find.byType(ZoneEditor));
    await tester.dragFrom(
      page - const Offset(80, 80),
      const Offset(160, 120),
      kind: PointerDeviceKind.stylus,
    );
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle grappe'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Carrosserie');
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    final sprue = await db.select(db.sprues).getSingle();
    expect(sprue.name, 'Carrosserie');
    expect(sprue.pageId, isNotNull);
    expect(sprue.width, greaterThan(0));
    expect(find.text('12 pièces · zone tracée'), findsOneWidget);
    // On the plan and in the list.
    expect(find.text('Carrosserie'), findsNWidgets(2));

    // Its zone can be cleared.
    await tester.tap(find.text('Effacer la zone de Carrosserie'));
    await tester.pumpAndSettle();
    expect(find.text('12 pièces · pas de zone'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kit brands can be added from the manage screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Gérer les marques'));
    await tester.pumpAndSettle();

    expect(find.text('Marques de maquettes'), findsOneWidget);
    expect(find.text('12 marques'), findsOneWidget);
    expect(find.text('Airfix'), findsOneWidget);
    await tester.tap(find.text('Ajouter une marque'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Kinetic');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // 12 starter brands + Kinetic (sorted, so maybe below the visible list).
    expect(find.text('13 marques'), findsOneWidget);
  });

  testWidgets('a kit can be edited and deleted', (tester) async {
    await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Tiger I',
            manufacturer: 'Tamiya',
            reference: '35216',
            scale: '1/35',
          ),
        );
    await pumpApp(tester);

    // Tapping a kit opens its manual; its form is behind "1 Fiche".
    await tester.tap(find.text('Tiger I'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('1 Fiche'));
    await tester.tap(find.text('1 Fiche'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier la maquette'), findsOneWidget);
    await tester.tap(find.text('En cours').last);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '1 en cours · 0 en préparation · 0 dans le stock de boîtes · '
        '0 terminée',
      ),
      findsOneWidget,
    );

    // Now in progress, it opens on its resume screen; deleting from the
    // form also leaves that screen.
    await tester.tap(find.text('Tiger I'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fiche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Tiger I'), findsNothing);
  });

  testWidgets('tapping Stock shows the stock screen with live counts', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stock'), findsWidgets);
    expect(find.text('0 peinture · 0 consommable'), findsOneWidget);
  });

  testWidgets('a personal match is saved from the catalogue', (tester) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Catalogue'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Code ou nom (XF-62, olive…)'),
      'olive',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('XF-62'));
    await tester.pumpAndSettle();
    expect(find.text('Correspondances (0)'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Marque, code ou nom (70.887, olive…)'),
      '70887',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Vallejo 70.887', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer la correspondance'));
    await tester.pumpAndSettle();
    expect(find.text('Correspondances (1)'), findsOneWidget);

    final match = await db.select(db.paintMatches).getSingle();
    expect(match.confidence, MatchConfidence.close);
    expect(match.source, MatchSource.personal);

    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    // XF-62 now shows one match in the table (70.887 is not in the
    // "olive" search).
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('catalogue offers the brand ranges and a new range entry', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Catalogue'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une référence'));
    await tester.pumpAndSettle();

    // Tamiya is preselected: its range is proposed in the list.
    expect(
      find.widgetWithText(DropdownButtonFormField<String>, 'Acrylic Mini'),
      findsOneWidget,
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Nouvelle gamme').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nouvelle gamme'),
      'Acrylic Paint',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Code'), 'x-18');
    await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'Semi Gloss');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField).first, 'x18');
    await tester.pumpAndSettle();
    expect(find.text('Acrylic Paint'), findsOneWidget);
    expect(find.text('X-18'), findsOneWidget);
  });

  testWidgets('a whole brand can be deleted from the manage screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Catalogue'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gérer'));
    await tester.pumpAndSettle();

    expect(find.text('Gérer le catalogue'), findsOneWidget);
    expect(find.text('Gammes Tamiya'), findsOneWidget);
    // Humbrol and Mr. Hobby both have one range of 12 references.
    expect(find.text('1 gamme · 12 références'), findsNWidgets(2));

    // Humbrol is the third brand: open its menu and delete it.
    await tester.tap(find.byTooltip('Actions').at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer la marque Humbrol ?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Humbrol'), findsNothing);
    expect(find.text('Marque Humbrol supprimée'), findsOneWidget);
  });

  testWidgets('adding another brand selects it without error', (tester) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Autre marque'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Ammo');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ammo'), findsOneWidget);
    expect(
      find.text('Aucune référence de cette marque dans le catalogue.'),
      findsOneWidget,
    );
  });

  testWidgets('adding two pots with Suivant then Terminé fills the stock', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('1er ajout'), findsOneWidget);

    // First addition: Vallejo 70.950, two closed pots and an opened one.
    await tester.tap(find.text('Vallejo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Référence'),
      '70950',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('70.950'));
    await tester.pumpAndSettle();
    Finder plus(String kind) => find.byWidgetPredicate(
      (w) => w is Icon && w.semanticLabel == 'Un pot $kind de plus',
    );
    await tester.tap(plus('fermé'));
    await tester.tap(plus('ouvert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();

    // Brand stays selected: Vallejo results are listed again.
    expect(find.text('2e ajout · 1 déjà enregistré'), findsOneWidget);
    expect(find.text('70.951'), findsOneWidget);

    // Second addition, then back to the stock.
    await tester.enterText(
      find.widgetWithText(TextField, 'Référence'),
      '70951',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('70.951'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();

    expect(find.text('2 peintures · 0 consommable'), findsOneWidget);
    expect(find.text('70.950'), findsOneWidget);
    final items = await db.select(db.stockItems).get();
    expect(
      [for (final i in items) (i.closedCount, i.openedCount)],
      [(2, 1), (1, 0)],
    );
  });
}
