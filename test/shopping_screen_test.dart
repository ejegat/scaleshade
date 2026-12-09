import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/shopping/purchase_repository.dart';
import 'package:scaleshade/features/shopping/ordered_screen.dart';
import 'package:scaleshade/features/shopping/shopping_screen.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('to buy, ordered, received', (tester) async {
    tester.view.physicalSize = const Size(1180, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final kits = KitRepository(db);
    late int xf64;
    await tester.runAsync(() async {
      final audi = await kits.addKit(
        name: 'Audi R8',
        manufacturer: 'Nunu Model',
        reference: 'PN24004',
        scale: '1/24',
        status: KitStatus.preparing,
      );
      await kits.addKit(
        name: 'BMW M8',
        manufacturer: 'Platz',
        reference: 'PN24007',
        scale: '1/24',
        status: KitStatus.inProgress,
      );
      final catalog = await CatalogRepository(db).watchCatalog().first;
      xf64 = catalog.firstWhere((e) => e.paint.code == 'XF-64').paint.id;
      await PaletteRepository(db)
          .addSwatch(kitId: audi, manualCode: 'XF-64', manualPaintId: xf64);
      await PurchaseRepository(db).addFree(label: 'Colle extra fine');
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: ShoppingScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('À ACHETER (2)'), findsOneWidget);
    expect(find.text('XF-64'), findsOneWidget);
    expect(find.text('Colle extra fine'), findsOneWidget);
    expect(find.textContaining('Audi R8 : couleur 1'), findsOneWidget);
    // Filter by kit: the free article belongs to none.
    await tester.tap(find.text('Audi R8 (1)'));
    await tester.pumpAndSettle();
    expect(find.text('À ACHETER (1)'), findsOneWidget);
    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();

    // "Exporter": the format, PDF first.
    await tester.tap(find.text('Exporter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 articles à acheter'), findsOneWidget);
    expect(find.text('Markdown'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    // "Je ne trouve pas" opens the panel beside the list.
    await tester.tap(find.text('Je ne trouve pas'));
    await tester.pumpAndSettle();
    expect(find.text('Marques vendues par le site'), findsOneWidget);
    expect(find.text('Choisir'), findsWidgets);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Commandé').first);
    await tester.pumpAndSettle();
    // Ordered: it leaves the list for the « Commandé » screen.
    expect(find.text('À ACHETER (1)'), findsOneWidget);
    expect(find.textContaining('passe dans « Commandé »'), findsOneWidget);
    expect(find.text('Reçu'), findsNothing);
    expect(find.text('1 à acheter'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });

  testWidgets('« Commandé »: received on the line, or the whole order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late int xf64;
    late int xf7;
    await tester.runAsync(() async {
      final audi = await KitRepository(db).addKit(
        name: 'Audi R8',
        manufacturer: 'Nunu Model',
        reference: 'PN24004',
        scale: '1/24',
        status: KitStatus.preparing,
      );
      final catalog = await CatalogRepository(db).watchCatalog().first;
      int id(String code) =>
          catalog.firstWhere((e) => e.paint.code == code).paint.id;
      xf64 = id('XF-64');
      xf7 = id('XF-7');
      final palette = PaletteRepository(db);
      await palette.addSwatch(
        kitId: audi,
        manualCode: 'XF-64',
        manualPaintId: xf64,
      );
      await palette.addSwatch(
        kitId: audi,
        manualCode: 'XF-7',
        manualPaintId: xf7,
      );
      // Everything ordered before the screen opens.
      final now = DateTime.now();
      for (final mark in [
        PurchaseMarksCompanion.insert(paintId: Value(xf64)),
        PurchaseMarksCompanion.insert(paintId: Value(xf7)),
        PurchaseMarksCompanion.insert(
          label: const Value('Colle extra fine'),
          addedByHand: const Value(true),
        ),
      ]) {
        await db
            .into(db.purchaseMarks)
            .insert(mark.copyWith(orderedAt: Value(now)));
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: OrderedScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('3 articles en attente de réception · 1 commande'),
      findsOneWidget,
    );
    expect(find.textContaining('COMMANDE DU'), findsOneWidget);

    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    // "Reçu" on one line: the reception opens on it, no dialog.
    await tester.tap(find.text('Reçu').first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('réception en cours'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Un pot de plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mettre en stock'));
    await settle();
    expect(
      find.text('2 articles en attente de réception · 1 commande'),
      findsOneWidget,
    );

    // "Tout réceptionner": every line, one left out, one "Mettre en stock".
    await tester.tap(find.text('Tout réceptionner'));
    await tester.pumpAndSettle();
    expect(find.text('réception en cours'), findsNWidgets(2));
    await tester.tap(find.text('Retirer').first);
    await tester.pumpAndSettle();
    expect(find.text('réception en cours'), findsOneWidget);
    await tester.tap(find.text('Mettre en stock (1 article)'));
    await settle();
    expect(
      find.text('1 article en attente de réception · 1 commande'),
      findsOneWidget,
    );
    final stock = await tester.runAsync(() => db.select(db.stockItems).get());
    expect(stock!.length, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
