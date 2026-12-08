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
    expect(find.text('COMMANDÉ (1)'), findsOneWidget);
    expect(find.text('À ACHETER (1)'), findsOneWidget);

    await tester.tap(find.text('Reçu'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Un pot de plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter au stock'));
    // "Reçu" writes in a transaction: let it run for real.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('COMMANDÉ (1)'), findsNothing);
    final stock = await tester.runAsync(() => db.select(db.stockItems).get());
    expect([for (final s in stock!) (s.paintId, s.closedCount)], [(xf64, 2)]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
