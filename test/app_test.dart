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
import 'package:scaleshade/core/navigation/home_shell.dart';
import 'package:scaleshade/core/widgets/nuancier_buttons.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/manual/annotations.dart';
import 'package:scaleshade/features/manual/manual_screen.dart';
import 'package:scaleshade/features/manual/notes.dart';
import 'package:scaleshade/features/palette/palette_screen.dart';
import 'package:scaleshade/features/placements/step_page_view.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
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

  Future<void> tapRail(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byKey(HomeShell.railKey),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('rail groups its entries and opens on the kits in progress', (
    tester,
  ) async {
    await pumpApp(tester);

    final rail = find.byKey(HomeShell.railKey);
    double top(String label) => tester
        .getTopLeft(find.descendant(of: rail, matching: find.text(label)))
        .dy;
    // Family titles, then entries in order; Apprentissage and Sauvegarde at
    // the bottom.
    final order = [
      'Maquettes',
      'En cours',
      'Réserve',
      'Atelier',
      'Stock',
      'Nuancier',
      'Achats',
      'Commandé',
      'Apprentissage',
      'Sauvegarde',
    ];
    for (var i = 1; i < order.length; i++) {
      expect(top(order[i]), greaterThan(top(order[i - 1])), reason: order[i]);
    }
    // The rail fits a 1280×800 tablet without scrolling, with room to spare
    // for the Android bars.
    final scroll = tester.widget<SingleChildScrollView>(
      find.descendant(of: rail, matching: find.byType(SingleChildScrollView)),
    );
    expect(scroll.controller, isNull);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: rail, matching: find.byType(Scrollable)),
    );
    expect(scrollable.position.maxScrollExtent, 0);
    expect(top('Apprentissage') - top('Commandé'), greaterThan(80));
    // Icons and labels are centred in the rail.
    final railCentre = tester.getCenter(rail).dx;
    for (final label in ['En cours', 'Stock', 'Apprentissage', 'Sauvegarde']) {
      final text = find.descendant(of: rail, matching: find.text(label));
      expect(
        tester.getCenter(text).dx,
        moreOrLessEquals(railCentre, epsilon: 1),
      );
    }
    // Every entry is at least 44 px high.
    for (final label in order.where(
      (l) => l != 'Maquettes' && l != 'Atelier',
    )) {
      final entry = find.ancestor(
        of: find.descendant(of: rail, matching: find.text(label)),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(entry).height, greaterThanOrEqualTo(44));
    }

    expect(
      find.text('0 en cours · 0 en préparation · 0 terminée'),
      findsOneWidget,
    );
    await tapRail(tester, 'Réserve');
    expect(find.text('0 boîte pas encore commencée'), findsOneWidget);
  });

  testWidgets('a new kit joins the box stash and a second one warns', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapRail(tester, 'Réserve');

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
    expect(find.text('Pas commencée · en réserve'), findsOneWidget);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('1 boîte pas encore commencée'), findsOneWidget);
    expect(find.text('Spitfire Mk.I'), findsOneWidget);

    // Same reference again: the duplicate alert shows up while typing.
    await fillKit();
    expect(
      find.text('Cette référence est déjà dans votre réserve (1 exemplaire).'),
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
    // The opened box left the stash for "En cours".
    expect(find.text('1 boîte pas encore commencée'), findsOneWidget);

    // A kit of the box stash is prepared from its manual.
    await tester.tap(find.text('Spitfire Mk.I'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Préparer la maquette'));
    await tester.pumpAndSettle();
    expect(find.text('Préparer la maquette'), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('0 boîte pas encore commencée'), findsOneWidget);
    expect(find.textContaining('Aucune boîte en réserve.'), findsOneWidget);

    // Both are now listed in "En cours".
    await tapRail(tester, 'En cours');
    expect(
      find.text('0 en cours · 2 en préparation · 0 terminée'),
      findsOneWidget,
    );
    expect(find.text('Spitfire Mk.I'), findsNWidgets(2));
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
    await tapRail(tester, 'Réserve');
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 Palette et bilan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucune couleur pour'), findsOneWidget);

    Future<void> addColour(String code) async {
      await tester.tap(find.text('Ajouter une couleur'));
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

    // The shopping list is computed: the palette only leads to it.
    expect(find.text('Voir la liste d’achats'), findsOneWidget);

    // Back to the manual through the header tabs.
    await tester.ensureVisible(find.text('2 Notice'));
    await tester.tap(find.text('2 Notice'));
    await tester.pumpAndSettle();
    expect(find.byType(ManualScreen), findsOneWidget);
    expect(find.byType(PaletteScreen), findsNothing);
  });

  testWidgets('a decal is laid at a step, then linked on the marking page', (
    tester,
  ) async {
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Spitfire',
            manufacturer: 'Tamiya',
            reference: '61119',
            scale: '1/48',
          ),
        );
    final pageIds = [
      for (var n = 1; n <= 2; n++)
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
            ),
    ];
    await StepRepository(db).addStep(kitId, pageIds[0], wholePage);
    await MarkingRepository(db).setPageMarking(kitId, pageIds[1]);

    await pumpApp(tester);
    await tapRail(tester, 'Réserve');
    await tester.tap(find.text('Spitfire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6 Pastilles'));
    await tester.pumpAndSettle();

    // Tool "Décal": 1, 4, then the printed marker.
    await tester.tap(find.text('Décal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('decal-key-1')));
    await tester.tap(find.byKey(const ValueKey('decal-key-4')));
    await tester.pumpAndSettle();
    expect(find.text('nouveau sur la planche'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.byType(StepPageView)));
    await tester.pumpAndSettle();
    final atStep = await db.select(db.decalPlacements).getSingle();

    // On to the final marking: 14 is offered to be linked.
    await tester.tap(find.byTooltip('Étape suivante'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Marquage final', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Page de marquage'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('decal-key-1')));
    await tester.tap(find.byKey(const ValueKey('decal-key-4')));
    await tester.pumpAndSettle();
    expect(find.text('posé ét. 1'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.byType(StepPageView)));
    await tester.pumpAndSettle();
    expect(find.text('Déjà posé à l’étape 1'), findsOneWidget);
    await tester.tap(find.text('Relier à l’étape 1'));
    await tester.pumpAndSettle();
    final all = await db.select(db.decalPlacements).get();
    expect(all, hasLength(2));
    expect(all.last.linkedPlacementId, atStep.id);

    // Any other number is typed on the keyboard.
    await tester.tap(find.byKey(const ValueKey('decal-key-K')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'KB-3');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('KB-3'), findsOneWidget);
    expect(find.text('nouveau sur la planche'), findsOneWidget);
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
    await PartsRepository(db).addSprue(kitId, 'B', 14);

    await pumpApp(tester);
    await tapRail(tester, 'Réserve');
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6 Pastilles'));
    await tester.pumpAndSettle();
    expect(find.text('Rien de posé sur cette étape.'), findsOneWidget);

    // Tool "Peinture": the colour, then its printed marker.
    await tester.tap(find.widgetWithText(InkWell, 'XF-62'));
    await tester.pumpAndSettle();
    final centre = tester.getCenter(find.byType(StepPageView));
    await tester.tapAt(centre);
    await tester.pumpAndSettle();
    final mark = await db.select(db.colourMarks).getSingle();
    expect(mark.stepId, stepId);
    // The tap in the middle of the zone is in the middle of the zone on the
    // page.
    expect(mark.left + mark.width / 2, closeTo(0.5, 0.02));
    expect(mark.top + mark.height / 2, closeTo(0.3, 0.02));
    expect(find.text('Repère sans pièce'), findsOneWidget);

    // Tool "Pièce": B, 1, 2, then the part's printed reference next to the
    // marker; the marker's colour is proposed.
    await tester.tap(find.text('Pièce'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('keypad-1')));
    await tester.tap(find.byKey(const ValueKey('keypad-2')));
    await tester.pumpAndSettle();
    expect(find.text('B12'), findsOneWidget);
    await tester.tapAt(centre + const Offset(30, 10));
    await tester.pumpAndSettle();
    expect(find.text('Couleurs de B12 · étape 1'), findsOneWidget);
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    final placed = await db.select(db.placements).getSingle();
    final b12 = await db.select(db.parts).get();
    expect(b12.firstWhere((p) => p.id == placed.partId).reference, 'B12');
    final colour = await db.select(db.placementColours).getSingle();
    expect(colour.swatchId, mark.swatchId);
    expect(find.text('Repère sans pièce'), findsNothing);

    // A part not declared is added only when Eric agrees.
    await tester.tap(find.byKey(const ValueKey('keypad-9')));
    await tester.tap(find.byKey(const ValueKey('keypad-9')));
    await tester.pumpAndSettle();
    expect(find.text('non déclarée'), findsOneWidget);
    await tester.tapAt(centre + const Offset(-60, 40));
    await tester.pumpAndSettle();
    expect(find.text('B99 n’est pas déclarée'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(await db.select(db.placements).get(), hasLength(1));

    // Hiding the swatches shows the bare page.
    await tester.tap(find.text('Pastilles'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Pièce B12'), findsNothing);

    await tester.tap(find.text('Étape vérifiée'));
    await tester.pumpAndSettle();
    final zone = await db.select(db.stepZones).getSingle();
    expect(zone.isVerified, isTrue);
    expect(find.text('Reprendre l’étape'), findsOneWidget);
  });

  testWidgets('workbench, arrival on a step, tick and finish it', (
    tester,
  ) async {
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
              number: int.parse(part.substring(1)),
              reference: part,
            ),
          );
      final placementId = await db
          .into(db.placements)
          .insert(
            PlacementsCompanion.insert(
              stepId: stepIds[step],
              partId: partId,
              pageId: pageId,
              x: 0.5,
              y: 0.2 + step / 2,
            ),
          );
      await db
          .into(db.placementColours)
          .insert(
            PlacementColoursCompanion.insert(
              placementId: placementId,
              swatchId: swatchId,
            ),
          );
    }

    await pumpApp(tester);
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    // A kit in progress opens on its workbench, on the planning (lot 10).
    await tester.tap(find.text('Arbre par étape'));
    await tester.pumpAndSettle();
    expect(
      find.text('Étape 1 sur 2 · 0 terminée · 0 couleur peinte sur 3'),
      findsOneWidget,
    );
    expect(find.text('Étape 1'), findsOneWidget);
    // « À prévoir »: XF-62 has no catalogue paint here, so it is a code to
    // link, not a paint to buy (lot 12), in « À prévoir » and in the
    // panel of step 1; then what blocks step 1 and what can be painted
    // ahead.
    expect(
      find.textContaining('Code sans peinture : XF-62 · à lier au nuancier'),
      findsNWidgets(2),
    );
    expect(find.textContaining('débloque'), findsNothing);
    expect(find.text('À peindre avant l’étape 1'), findsOneWidget);
    expect(find.text('XF-62 · C8 et C9'), findsOneWidget);
    expect(find.text('XF-62 · D4, pour l’étape 2'), findsOneWidget);
    expect(find.text('Cocher peinte'), findsNothing);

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

    // Back to the planning, on step 2, the step shown last.
    await tester.tap(find.byTooltip('Retour au planning'));
    await tester.pumpAndSettle();
    expect(find.text('Étape 2'), findsOneWidget);
    expect(
      find.text('Étape 2 sur 2 · 1 terminée · 2 couleurs peintes sur 3'),
      findsOneWidget,
    );
    expect(find.text('Marquer terminée'), findsOneWidget);
    expect(find.text('À peindre avant l’étape 2'), findsOneWidget);

    // The other views are tabs of the workbench.
    await tester.tap(find.text('Par grappe'));
    await tester.pumpAndSettle();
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
    final painted = await db.select(db.placementColours).get();
    expect(painted.every((p) => p.isPainted), isTrue);

    await tester.tap(find.text('Planning'));
    await tester.pumpAndSettle();
    expect(
      find.text('Rien à peindre avant l’étape 2 : vous pouvez l’assembler.'),
      findsOneWidget,
    );
    // Nothing left to paint: step 2 opens without a question.
    await tester.tap(find.text('Ouvrir l’étape 2'));
    await tester.pumpAndSettle();
    expect(find.text('1 sur 1 peinte'), findsOneWidget);
  });

  testWidgets('a stylus note on a step is saved on the whole page', (
    tester,
  ) async {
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
    await pumpApp(tester);
    await tapRail(tester, 'Réserve');
    await tester.tap(find.text('Zero'));
    await tester.pumpAndSettle();
    // The manual tab keeps the pages only.
    expect(find.text('Page 1 / 1'), findsOneWidget);
    expect(find.text('Annotations'), findsNothing);

    await tester.tap(find.text('6 Pastilles'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesToolbar), findsNothing);
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesToolbar), findsOneWidget);

    final centre = tester.getCenter(find.byType(StepPageView));
    final stylus = await tester.startGesture(
      centre,
      kind: PointerDeviceKind.stylus,
    );
    for (var i = 0; i < 5; i++) {
      await stylus.moveBy(const Offset(20, 10));
      await tester.pump();
    }
    await stylus.up();
    await tester.pumpAndSettle();

    final saved = await db.select(db.manualPages).getSingle();
    final strokes = decodeStrokes(saved.annotations);
    expect(strokes, hasLength(1));
    // The middle of the step zone is in the middle of the zone on the page.
    expect(strokes.single.points.first.dx, closeTo(0.5, 0.02));
    expect(strokes.single.points.first.dy, closeTo(0.3, 0.02));
    // Nothing placed by the stylus while writing.
    expect(await db.select(db.colourMarks).get(), isEmpty);

    // A finger does not write.
    await tester.dragFrom(centre, const Offset(50, 50));
    await tester.pumpAndSettle();
    final after = await db.select(db.manualPages).getSingle();
    expect(decodeStrokes(after.annotations), hasLength(1));

    // "Annuler" takes the stroke back.
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    final undone = await db.select(db.manualPages).getSingle();
    expect(undone.annotations, isNull);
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
    await tapRail(tester, 'Réserve');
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

  testWidgets('sprues are declared on the Pièces tab, parts created', (
    tester,
  ) async {
    await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Audi R8',
            manufacturer: 'Nunu Model',
            reference: 'PN24001',
            scale: '1/24',
          ),
        );
    await pumpApp(tester);
    await tapRail(tester, 'Réserve');
    await tester.tap(find.text('Audi R8'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('4 Pièces'));
    await tester.tap(find.text('4 Pièces'));
    await tester.pumpAndSettle();
    expect(find.text('Pièces de la boîte'), findsOneWidget);

    // Two sprues of 30: the letter is proposed, the count typed once.
    await tester.enterText(find.widgetWithText(TextField, 'Pièces'), '30');
    await tester.pump();
    await tester.tap(find.text('Ajouter'));
    // Let the database write finish before the next sprue.
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'B',
    );
    await tester.tap(find.text('Ajouter'));
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    expect(
      [for (final s in await db.select(db.sprues).get()) s.name],
      ['A', 'B'],
    );
    expect(await db.select(db.parts).get(), hasLength(60));
    expect(find.text('Grappe A'), findsOneWidget);
    // The sprue just added shows its parts.
    expect(find.text('B30'), findsOneWidget);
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
    await tester.tap(find.widgetWithText(SwatchButton, 'Ajouter'));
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
    await tapRail(tester, 'Réserve');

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
    // Now in progress, it left the stash for "En cours".
    expect(find.text('Tiger I'), findsNothing);
    await tapRail(tester, 'En cours');
    expect(
      find.text('1 en cours · 0 en préparation · 0 terminée'),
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
    await tester.tap(find.widgetWithText(SwatchButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Tiger I'), findsNothing);
  });

  testWidgets('tapping Stock shows the stock screen with live counts', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(
      find.descendant(
        of: find.byKey(HomeShell.railKey),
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
        of: find.byKey(HomeShell.railKey),
        matching: find.text('Nuancier'),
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
      '70893',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('70.893'));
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
    // XF-62 now shows one match in the table (70.893 is not in the
    // "olive" search).
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('catalogue offers the brand ranges and a new range entry', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(HomeShell.railKey),
        matching: find.text('Nuancier'),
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
    await tester.tap(find.widgetWithText(SwatchButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField).first, 'x18');
    await tester.pumpAndSettle();
    expect(find.text('Tamiya · Acrylic Paint'), findsOneWidget);
    expect(find.text('X-18'), findsOneWidget);
  });

  testWidgets('a whole brand can be deleted from the manage screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(HomeShell.railKey),
        matching: find.text('Nuancier'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gérer'));
    await tester.pumpAndSettle();

    expect(find.text('Gérer le nuancier'), findsOneWidget);
    expect(find.text('Gammes Tamiya'), findsOneWidget);
    // Humbrol and Mr. Hobby both have one range of 12 references.
    expect(find.text('1 gamme · 12 références'), findsNWidgets(2));

    // Humbrol is the third brand: open its menu and delete it.
    await tester.tap(find.byTooltip('Actions').at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer la marque Humbrol ?'), findsOneWidget);
    await tester.tap(find.widgetWithText(SwatchButton, 'Supprimer'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Humbrol'), findsNothing);
    expect(find.text('Marque Humbrol supprimée'), findsOneWidget);
  });

  testWidgets('adding another brand selects it without error', (tester) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(HomeShell.railKey),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Autre marque'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Ammo');
    await tester.tap(find.widgetWithText(SwatchButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ammo'), findsOneWidget);
    expect(
      find.text('Aucune référence de cette marque dans le nuancier.'),
      findsOneWidget,
    );
  });

  testWidgets('adding two pots with Suivant then Terminé fills the stock', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(HomeShell.railKey),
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
      (w) => w is Semantics && w.properties.label == 'Ajouter un pot $kind',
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
