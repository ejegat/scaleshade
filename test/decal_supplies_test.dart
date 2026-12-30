import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/needs/kit_needs.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/shopping/purchase_list.dart';
import 'package:scaleshade/features/shopping/purchase_repository.dart';
import 'package:scaleshade/features/shopping/shopping_list.dart';
import 'package:scaleshade/features/stock/consumable_dialog.dart';
import 'package:scaleshade/features/stock/consumable_kinds.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';

/// Brick 10d-1: gloss varnish, matt varnish and softener, generic needs of
/// a kit with decals, met by any consumable of the kind.
void main() {
  late AppDatabase db;
  late StockRepository stock;
  late PurchaseRepository purchases;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    stock = StockRepository(db);
    purchases = PurchaseRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Spitfire',
      manufacturer: 'Tamiya',
      reference: '61119',
      scale: '1/48',
      status: KitStatus.inProgress,
    );
  });
  tearDown(() => db.close());

  Future<int> layDecal() async {
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
            imageWidth: const Value(1000),
            imageHeight: const Value(1400),
          ),
        );
    await StepRepository(db).addStep(kitId, pageId, wholePage);
    final stepId = (await StepRepository(
      db,
    ).watchSteps(kitId).first).single.step.id;
    final decals = DecalRepository(db);
    return decals.placeDecal(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      sheetId: await decals.boxSheetOf(kitId),
      number: '14',
      box: (left: 0.4, top: 0.4, width: 0.04, height: 0.03),
    );
  }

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

  List<String> toBuy(PurchaseList list) => [
    for (final l in list.toBuy) l.title,
  ];

  test('no decal, no supply needed', () async {
    final needs = await read<KitNeeds>(kitNeedsProvider(kitId));
    expect(needs.supplies, isEmpty);
    expect(toBuy(await read<PurchaseList>(purchaseListProvider)), isEmpty);
  });

  test('a decal: the three supplies, met by any product of the kind', () async {
    await layDecal();
    var needs = await read<KitNeeds>(kitNeedsProvider(kitId));
    expect(needs.missingSupplies, decalSupplyKinds);
    var list = await read<PurchaseList>(purchaseListProvider);
    expect(toBuy(list), [
      'Assouplissant (au choix)',
      'Vernis brillant (au choix)',
      'Vernis mat (au choix)',
    ]);
    final softener = list.toBuy.first;
    expect(softener.kind, ConsumableKind.decalSoftener);
    expect(lineDetails(softener), contains('Pour les décalques : Spitfire.'));

    // Mr. Mark Softer, of the softener kind, whatever the kit's brand.
    await stock.addConsumable(
      'Mr. Mark Softer',
      closed: 1,
      kind: ConsumableKind.decalSoftener,
    );
    // A gloss varnish with no kind: it does not count until it gets one.
    final x22 = await stock.addConsumable('Tamiya X-22', closed: 1);
    needs = await read<KitNeeds>(kitNeedsProvider(kitId));
    expect(needs.missingSupplies, [
      ConsumableKind.glossVarnish,
      ConsumableKind.mattVarnish,
    ]);
    expect(
      needs.supplies.first.stock?.label,
      isNull,
      reason: 'no gloss varnish yet',
    );

    await stock.updateConsumable(
      x22,
      label: 'Tamiya X-22',
      kind: ConsumableKind.glossVarnish,
    );
    needs = await read<KitNeeds>(kitNeedsProvider(kitId));
    expect(needs.missingSupplies, [ConsumableKind.mattVarnish]);
    expect(needs.supplies.first.stock?.label, 'Tamiya X-22');
    list = await read<PurchaseList>(purchaseListProvider);
    expect(toBuy(list), ['Vernis mat (au choix)']);

    // Empty: needed again.
    await stock.setCounts(x22, closed: 0, opened: 0);
    needs = await read<KitNeeds>(kitNeedsProvider(kitId));
    expect(needs.missingSupplies, [
      ConsumableKind.glossVarnish,
      ConsumableKind.mattVarnish,
    ]);
  });

  test('decals laid: matt varnish only, until the step is finished', () async {
    final id = await layDecal();
    final decals = DecalRepository(db);
    Future<List<ConsumableKind>> missing() async =>
        (await read<KitNeeds>(kitNeedsProvider(kitId))).missingSupplies;

    await decals.setApplied(id, true);
    expect(await missing(), [ConsumableKind.mattVarnish]);
    expect(toBuy(await read<PurchaseList>(purchaseListProvider)), [
      'Vernis mat (au choix)',
    ]);
    final steps = StepRepository(db);
    final stepId = (await steps.watchSteps(kitId).first).single.step.id;
    await steps.setDone(stepId, true);
    expect(await missing(), isEmpty);
    expect(toBuy(await read<PurchaseList>(purchaseListProvider)), isEmpty);

    // A step finished with a decal left: all three again.
    await decals.setApplied(id, false);
    expect(await missing(), decalSupplyKinds);
    await steps.setDone(stepId, false);

    // Damaged, undecided: something is left to do.
    await decals.setDamaged(id);
    expect(await missing(), decalSupplyKinds);
    // Ignored: nothing to varnish.
    await decals.setDamaged(id, outcome: DecalDamageOutcome.ignored);
    expect(await missing(), isEmpty);
  });

  test('ordered then received: a consumable of the kind', () async {
    await layDecal();
    var list = await read<PurchaseList>(purchaseListProvider);
    final matt = list.toBuy.firstWhere(
      (l) => l.kind == ConsumableKind.mattVarnish,
    );
    await purchases.order(matt);
    list = await read<PurchaseList>(purchaseListProvider);
    expect(list.ordered.single.kind, ConsumableKind.mattVarnish);
    expect(toBuy(list), hasLength(2));

    await purchases.receive(list.ordered.single.mark!, pots: 1);
    final item = (await stock.watchStock().first).single.item;
    expect(
      (item.label, item.consumableKind, item.closedCount),
      ('Vernis mat', ConsumableKind.mattVarnish, 1),
    );
    list = await read<PurchaseList>(purchaseListProvider);
    expect(list.ordered, isEmpty);
    expect(toBuy(list), [
      'Assouplissant (au choix)',
      'Vernis brillant (au choix)',
    ]);
  });

  test('a product of the kind entering the stock clears an order', () async {
    await layDecal();
    var list = await read<PurchaseList>(purchaseListProvider);
    await purchases.order(
      list.toBuy.firstWhere((l) => l.kind == ConsumableKind.decalSoftener),
    );
    await stock.addConsumable(
      'Micro Sol',
      closed: 1,
      kind: ConsumableKind.decalSoftener,
    );
    list = await read<PurchaseList>(purchaseListProvider);
    expect(list.ordered, isEmpty);
    expect(await db.select(db.purchaseMarks).get(), isEmpty);
  });

  test('a consumable cannot take the name of another', () async {
    await stock.addConsumable('Micro Sol');
    final other = await stock.addConsumable('Micro Set');
    expect(
      () => stock.updateConsumable(
        other,
        label: 'micro sol',
        kind: ConsumableKind.decalSoftener,
      ),
      throwsA(isA<DuplicateConsumableException>()),
    );
  });

  testWidgets('the dialog gives a name, a kind and pots', (tester) async {
    ConsumableInput? input;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => input = await showConsumableDialog(context),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('consumable-name')),
      'Micro Sol',
    );
    await tester.tap(find.text('Assouplissant'));
    await tester.tap(find.bySemanticsLabel('Ajouter un pot fermé'));
    await tester.pump();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(input, (
      name: 'Micro Sol',
      kind: ConsumableKind.decalSoftener,
      closed: 2,
      opened: 0,
    ));
  });
}
