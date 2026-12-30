import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_form_screen.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/shopping/purchase_list.dart';
import 'package:scaleshade/features/shopping/purchase_repository.dart';
import 'package:scaleshade/features/shopping/shopping_list.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/stock/decal_sheets.dart';
import 'package:scaleshade/features/stock/stock_screen.dart';

import 'support/schema_undo.dart';

/// Brick 10d-2: aftermarket decal sheets in the stock, on one kit at most.
void main() {
  late AppDatabase db;
  late DecalSheetRepository sheets;
  late DecalRepository decals;
  late int spitfire;
  late int hurricane;

  const box = (left: 0.4, top: 0.4, width: 0.04, height: 0.03);
  const cartograf = (
    brand: 'Cartograf',
    reference: '48-112',
    scale: '1/48',
    subject: 'Spitfire Mk.I, No. 19 Sqn',
  );

  Future<int> newKit(String name) => KitRepository(db).addKit(
    name: name,
    manufacturer: 'Tamiya',
    reference: name,
    scale: '1/48',
    status: KitStatus.preparing,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    sheets = DecalSheetRepository(db);
    decals = DecalRepository(db);
    spitfire = await newKit('Spitfire');
    hurricane = await newKit('Hurricane');
  });
  tearDown(() => db.close());

  Future<int> page(int kitId, int number) => db
      .into(db.manualPages)
      .insert(
        ManualPagesCompanion.insert(
          kitId: kitId,
          pageNumber: number,
          imagePath: 'manual_pages/kit_$kitId/p$number.jpg',
          imageWidth: const Value(1000),
          imageHeight: const Value(1400),
        ),
      );

  /// A step on a new page of [kitId]; returns (step, page).
  Future<(int, int)> step(int kitId) async {
    final pageId = await page(kitId, 1);
    await StepRepository(db).addStep(kitId, pageId, wholePage);
    final steps = await StepRepository(db).watchSteps(kitId).first;
    return (steps.single.step.id, pageId);
  }

  Future<SheetEntry> entry(int sheetId) async =>
      (await sheets.watchAftermarket().first).firstWhere(
        (e) => e.sheet.id == sheetId,
      );

  Future<T> read<T extends Object>(ProviderListenable<T?> provider) async {
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final sub = container.listen(provider, (_, _) {});
    try {
      for (var i = 0; i < 200 && sub.read() == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      return sub.read()!;
    } finally {
      container.dispose();
    }
  }

  test('a sheet in stock, then on a kit, then on another', () async {
    final id = await sheets.addSheet(cartograf);
    var e = await entry(id);
    expect((e.title, e.assigned, e.toBuy), ('Cartograf 48-112', false, false));
    expect(sheetDetails(e.sheet), '1/48 · Spitfire Mk.I, No. 19 Sqn');

    await sheets.assign(id, spitfire);
    e = await entry(id);
    expect(e.kit?.name, 'Spitfire');
    expect(
      [for (final s in await decals.watchSheets(spitfire).first) s.origin],
      [DecalSheetOrigin.kit, DecalSheetOrigin.aftermarket],
    );

    // Two decals of the sheet laid, and a box decal replaced by one of it.
    final (stepId, pageId) = await step(spitfire);
    Future<int> lay(int sheetId, String number) => decals.placeDecal(
      kitId: spitfire,
      stepId: stepId,
      pageId: pageId,
      sheetId: sheetId,
      number: number,
      box: box,
    );
    await lay(id, '7');
    await lay(id, '8');
    final boxDecal = await lay(await decals.boxSheetOf(spitfire), '3');
    await decals.setDamaged(
      boxDecal,
      outcome: DecalDamageOutcome.replaced,
      replacementSheetId: id,
      replacementNumber: '9',
    );
    expect((await entry(id)).placed, 2);
    expect(await sheets.leaving(id), (placed: 2, pages: 0));

    // On the Hurricane: what it had on the Spitfire goes.
    await sheets.assign(id, hurricane);
    expect((await entry(id)).kit?.name, 'Hurricane');
    final left = await decals.watchPlacedDecals(spitfire).first;
    expect([for (final d in left) d.number], ['3']);
    expect(
      (left.single.state, left.single.outcome, left.single.replacedBy),
      (DecalState.damaged, null, null),
    );
    expect(
      await (db.select(db.decals)..where((d) => d.sheetId.equals(id))).get(),
      isEmpty,
    );
  });

  test('a marker linked to a step counts for no decal more', () async {
    final id = await sheets.addSheet(cartograf, kitId: spitfire);
    final (stepId, pageId) = await step(spitfire);
    final markingPage = await page(spitfire, 2);
    await MarkingRepository(db).setPageMarking(spitfire, markingPage);
    final marking = (await MarkingRepository(
      db,
    ).watchMarkingSteps(spitfire).first).single.step.id;
    final laid = await decals.placeDecal(
      kitId: spitfire,
      stepId: stepId,
      pageId: pageId,
      sheetId: id,
      number: '7',
      box: box,
    );
    await decals.placeDecal(
      kitId: spitfire,
      stepId: marking,
      pageId: markingPage,
      sheetId: id,
      number: '7',
      box: box,
      linkedPlacementId: laid,
    );
    expect((await entry(id)).placed, 1);
    expect(await sheets.leaving(id), (placed: 1, pages: 0));
  });

  test('its marking notice leaves the kit with it', () async {
    final id = await sheets.addSheet(cartograf, kitId: spitfire);
    await page(spitfire, 1);
    final notice = [await page(spitfire, 2), await page(spitfire, 3)];
    await sheets.setNoticePages(id, notice);
    for (final p in notice) {
      await MarkingRepository(db).setPageMarking(spitfire, p);
    }
    expect(
      [for (final p in (await entry(id)).noticePages) p.pageNumber],
      [2, 3],
    );
    expect(
      await MarkingRepository(db).watchMarkingSteps(spitfire).first,
      hasLength(1),
    );
    expect(await sheets.leaving(id), (placed: 0, pages: 2));

    final files = await sheets.assign(id, null);
    expect(files, [
      'manual_pages/kit_$spitfire/p3.jpg',
      'manual_pages/kit_$spitfire/p2.jpg',
    ]);
    expect((await entry(id)).assigned, isFalse);
    final pages = await (db.select(
      db.manualPages,
    )..where((p) => p.kitId.equals(spitfire))).get();
    expect([for (final p in pages) p.pageNumber], [1]);
    expect(
      await MarkingRepository(db).watchMarkingSteps(spitfire).first,
      isEmpty,
    );
  });

  test('a deleted kit gives its sheets back to the stock', () async {
    final id = await sheets.addSheet(
      cartograf,
      kitId: spitfire,
      state: DecalSheetState.started,
    );
    await KitRepository(db).deleteKit(spitfire);
    final e = await entry(id);
    expect((e.assigned, e.sheet.stockState), (false, DecalSheetState.started));
    // The box sheet went with the kit.
    expect(
      await (db.select(
        db.decalSheets,
      )..where((s) => s.origin.equalsValue(DecalSheetOrigin.kit))).get(),
      hasLength(1),
    );
  });

  test('bought by hand: to buy, ordered, received', () async {
    final id = await sheets.addSheet(cartograf, toBuy: true);
    expect((await entry(id)).toBuy, isTrue);
    var list = await read<PurchaseList>(purchaseListProvider);
    final line = list.toBuy.single;
    expect(
      (line.title, line.key, line.isConsumable),
      ('Cartograf 48-112', 's:$id', false),
    );
    expect(lineBrand(line), 'Planche de décalques');
    expect(lineDetails(line), '1/48 · Spitfire Mk.I, No. 19 Sqn');
    expect([for (final g in byBrand(list.toBuy)) g.name], ['Décalques']);

    final purchases = PurchaseRepository(db);
    await purchases.order(line);
    list = await read<PurchaseList>(purchaseListProvider);
    expect(list.toBuy, isEmpty);
    expect((await entry(id)).ordered, isTrue);

    await purchases.receive(list.ordered.single.mark!, pots: 1);
    list = await read<PurchaseList>(purchaseListProvider);
    expect(list.ordered, isEmpty);
    final e = await entry(id);
    expect((e.mark, e.sheet.stockState), (null, DecalSheetState.fresh));
    expect(await db.select(db.stockItems).get(), isEmpty);

    // Off the list again by its switch.
    await sheets.setToBuy(id, true);
    await sheets.setToBuy(id, false);
    expect((await entry(id)).mark, isNull);
  });

  test('33 → 34: no sheet notice, no sheet to buy', () async {
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var fileDb = AppDatabase(NativeDatabase(file));
    final kit = await KitRepository(fileDb).addKit(
      name: 'Zero',
      manufacturer: 'Tamiya',
      reference: '61016',
      scale: '1/48',
      status: KitStatus.notStarted,
    );
    await fileDb.customStatement(
      'INSERT INTO manual_pages (kit_id, page_number, image_path) '
      "VALUES ($kit, 1, 'p1.jpg')",
    );
    await fileDb.customStatement(
      "INSERT INTO purchase_marks (label, added_by_hand) VALUES ('Mastic', 1)",
    );
    await undoVersion34(fileDb);
    await fileDb.customStatement('PRAGMA user_version = 33');
    await fileDb.close();

    fileDb = AppDatabase(NativeDatabase(file));
    final page = await fileDb.select(fileDb.manualPages).getSingle();
    expect((page.imagePath, page.decalSheetId), ('p1.jpg', null));
    final mark = await fileDb.select(fileDb.purchaseMarks).getSingle();
    expect((mark.label, mark.decalSheetId), ('Mastic', null));
    await fileDb.close();
  });

  test('34 → 35: a colour twice on a decal is kept once', () async {
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var fileDb = AppDatabase(NativeDatabase(file));
    final kit = await KitRepository(fileDb).addKit(
      name: 'Zero',
      manufacturer: 'Tamiya',
      reference: '61016',
      scale: '1/48',
      status: KitStatus.inProgress,
    );
    final pageId = await fileDb
        .into(fileDb.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kit,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    await StepRepository(fileDb).addStep(kit, pageId, wholePage);
    final repository = DecalRepository(fileDb);
    final palette = PaletteRepository(fileDb);
    final colours = [
      for (final code in ['XF-2', 'XF-7'])
        await palette.addSwatch(kitId: kit, manualCode: code),
    ];
    final id = await repository.placeDecal(
      kitId: kit,
      stepId: (await StepRepository(
        fileDb,
      ).watchSteps(kit).first).single.step.id,
      pageId: pageId,
      sheetId: await repository.boxSheetOf(kit),
      number: '7',
      box: box,
    );
    await repository.setDamaged(
      id,
      outcome: DecalDamageOutcome.painted,
      swatchIds: colours,
    );
    await undoVersion35(fileDb);
    final again =
        'INSERT INTO decal_placement_colours (placement_id, swatch_id) '
        'VALUES ($id, ${colours.first})';
    await fileDb.customStatement(again);
    expect(
      await fileDb.select(fileDb.decalPlacementColours).get(),
      hasLength(3),
    );
    await fileDb.customStatement('PRAGMA user_version = 34');
    await fileDb.close();

    fileDb = AppDatabase(NativeDatabase(file));
    addTearDown(() => fileDb.close());
    final placed = (await DecalRepository(
      fileDb,
    ).watchPlacedDecals(kit).first).single;
    expect(placed.swatchIds, colours);
    // Not twice any more.
    await expectLater(fileDb.customStatement(again), throwsA(anything));
  });

  testWidgets('Stock, category « Décalques »: the sheets and a card', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await sheets.addSheet(cartograf, kitId: spitfire);
      await sheets.addSheet((
        brand: 'Eduard',
        reference: 'D48-055',
        scale: '1/48',
        subject: 'Bf 109E',
      ));
    });
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: StockScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Décalques'));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter une planche'), findsOneWidget);
    expect(find.text('Toutes · 2'), findsOneWidget);
    expect(find.text('En stock · 1'), findsOneWidget);
    // The first, by name, is chosen: Cartograf, on the Spitfire.
    expect(find.text('Changer de maquette'), findsOneWidget);

    await tester.tap(find.text('Eduard D48-055'));
    await tester.pumpAndSettle();
    expect(find.text('En stock, sur aucune maquette.'), findsOneWidget);
    expect(find.text('Affecter à une maquette'), findsOneWidget);

    await tester.tap(find.text('En stock · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Cartograf 48-112'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });

  testWidgets('kit card: its sheets, one taken from the stock', (tester) async {
    late Kit kit;
    late int eduard;
    await tester.runAsync(() async {
      await sheets.addSheet(cartograf, kitId: spitfire);
      eduard = await sheets.addSheet((
        brand: 'Eduard',
        reference: 'D48-055',
        scale: '1/48',
        subject: 'Bf 109E',
      ));
      kit = (await KitRepository(
        db,
      ).watchKits().first).firstWhere((k) => k.id == spitfire);
    });
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: KitFormScreen(kit: kit),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Planche de la boîte', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Cartograf 48-112', findRichText: true),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Ajouter une planche'));
    await tester.tap(find.text('Ajouter une planche'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('stock-sheet-$eduard')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Eduard D48-055', findRichText: true),
      findsNWidgets(2), // its line and the notice
    );
    await tester.runAsync(() async {
      expect((await entry(eduard)).kit?.id, spitfire);
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
