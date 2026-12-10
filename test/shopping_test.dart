import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/export/export_document.dart';
import 'package:scaleshade/core/export/markdown.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/catalog/match_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/needs/needs_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/palette_review.dart';
import 'package:scaleshade/features/palette/scheme.dart';
import 'package:scaleshade/features/shopping/shopping_list.dart';
import 'package:scaleshade/features/shopping/purchase_list.dart';
import 'package:scaleshade/features/shopping/purchase_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';
import 'package:scaleshade/features/workbench/workbench_providers.dart';

void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late StockRepository stock;
  late MatchRepository matchRepo;
  late PaletteRepository palette;
  late PurchaseRepository purchases;
  late KitRepository kits;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    stock = StockRepository(db);
    matchRepo = MatchRepository(db);
    palette = PaletteRepository(db);
    purchases = PurchaseRepository(db);
    kits = KitRepository(db);
    kitId = await kits.addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: '24004',
      scale: '1/24',
      status: KitStatus.preparing,
    );
  });
  tearDown(() => db.close());

  Future<List<CatalogEntry>> entries() => catalog.watchCatalog().first;
  Future<CatalogEntry> entry(String code) async =>
      (await entries()).firstWhere((e) => e.paint.code == code);
  Future<int> paintId(String code) async => (await entry(code)).paint.id;
  Future<Kit> kit() async =>
      (await kits.watchKits().first).firstWhere((k) => k.id == kitId);

  Future<int> addSwatch(String code, {int? kit}) async => palette.addSwatch(
    kitId: kit ?? kitId,
    manualCode: code,
    manualPaintId: await paintId(code),
  );

  /// The shopping list as the screen gets it, once every stream answered.
  Future<PurchaseList> purchaseNow() async {
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final sub = container.listen(purchaseListProvider, (_, _) {});
    try {
      for (var i = 0; i < 200 && sub.read() == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      return sub.read()!;
    } finally {
      container.dispose();
    }
  }

  test(
    'resolveScheme: the kit scheme and the common colours, in order',
    () async {
      for (final (code, scheme) in [
        ('XF-64', 'B'),
        ('XF-62', null),
        ('XF-1', 'A'),
      ]) {
        await palette.addSwatch(
          kitId: kitId,
          manualCode: code,
          manualPaintId: await paintId(code),
          scheme: scheme,
        );
      }
      await stock.addPaintPots(await paintId('XF-62'), closed: 1);
      ResolvedScheme resolve(
        Kit k,
        List<PaletteSwatch> swatches,
        List<CatalogEntry> catalog,
        MatchIndex matches,
      ) => resolveScheme(
        kit: k,
        swatches: swatches,
        catalog: {for (final e in catalog) e.paint.id: e},
        matches: matches,
      );
      final swatches = await palette.watchSwatches(kitId).first;
      final all = await entries();
      final matches = await matchRepo.watchMatches().first;

      // No scheme chosen: the first one.
      var r = resolve(await kit(), swatches, all, matches);
      expect(r.schemes, ['A', 'B']);
      expect(r.scheme, 'A');
      expect(
        [for (final s in r.reviews) s.swatch.manualCode],
        ['XF-62', 'XF-1'],
      );
      expect([for (final s in r.missing) s.swatch.manualCode], ['XF-1']);

      await palette.setScheme(kitId, 'B');
      r = resolve(await kit(), swatches, all, matches);
      expect(
        [for (final s in r.reviews) s.swatch.manualCode],
        ['XF-64', 'XF-62'],
      );
      expect(r.byId[r.reviews.last.swatch.id]!.status, SwatchStatus.inStock);
      expect(r.summary.toBuy.single.paint.code, 'XF-64');
    },
  );

  test(
    'the list: needs of active kits minus the stock, one line each',
    () async {
      final bmw = await kits.addKit(
        name: 'BMW M8',
        manufacturer: 'Platz',
        reference: 'PN24007',
        scale: '1/24',
        status: KitStatus.inProgress,
      );
      final mcLaren = await kits.addKit(
        name: 'McLaren 570S',
        manufacturer: 'Tamiya',
        reference: '24345',
        scale: '1/24',
        status: KitStatus.notStarted,
      );
      await addSwatch('XF-64');
      await addSwatch('XF-1');
      await stock.addPaintPots(await paintId('XF-1'), closed: 1);
      await NeedsRepository(db).addConsumable(kitId, 'Apprêt gris');
      await addSwatch('XF-64', kit: bmw);
      await addSwatch('XF-7', kit: bmw);
      await stock.addPaintPots(await paintId('XF-7')); // empty: to buy
      await addSwatch('XF-62', kit: mcLaren); // not started: not counted
      expect(
        await purchases.addFree(paintId: await paintId('33'), note: 'stock'),
        isNotNull,
      );

      var list = await purchaseNow();
      expect(
        [for (final l in list.toBuy) l.title],
        ['Tamiya XF-7', 'Tamiya XF-64', 'Humbrol 33', 'Apprêt gris'],
      );
      expect(list.ordered, isEmpty);
      final red = list.toBuy[1];
      expect({for (final u in red.uses) u.kit.name}, {'Audi R8', 'BMW M8'});
      expect(list.toBuy.first.stock, isNotNull);
      expect(list.toBuy[2].isFree, isTrue);
      expect(list.toBuy[2].uses, isEmpty);
      expect(list.toBuy.last.isConsumable, isTrue);

      // A consumable in stock (same name, any case) leaves the list.
      await stock.addConsumable('apprêt GRIS', closed: 1);
      list = await purchaseNow();
      expect(list.toBuy.map((l) => l.title), isNot(contains('Apprêt gris')));
    },
  );

  test('"Commandé", "Annuler la commande", then "Reçu"', () async {
    await addSwatch('XF-64');
    var list = await purchaseNow();
    await purchases.order(list.toBuy.single);
    list = await purchaseNow();
    expect(list.toBuy, isEmpty);
    expect(list.ordered.single.title, 'Tamiya XF-64');
    expect(list.ordered.single.uses.single.kit.name, 'Audi R8');

    await purchases.cancelOrder(list.ordered.single.mark!);
    list = await purchaseNow();
    expect(list.toBuy.single.title, 'Tamiya XF-64');
    expect(list.ordered, isEmpty);
    expect(await purchases.watchMarks().first, isEmpty);

    await purchases.order(list.toBuy.single);
    list = await purchaseNow();
    await purchases.receive(list.ordered.single.mark!, pots: 2);
    list = await purchaseNow();
    expect([...list.toBuy, ...list.ordered], isEmpty);
    final entry = (await entries()).firstWhere((e) => e.paint.code == 'XF-64');
    expect(entry.stock!.closedCount, 2);

    // A free article ordered then cancelled stays on the list.
    await purchases.addFree(label: 'Colle');
    list = await purchaseNow();
    await purchases.order(list.toBuy.single);
    list = await purchaseNow();
    await purchases.cancelOrder(list.ordered.single.mark!);
    list = await purchaseNow();
    expect(list.toBuy.single.title, 'Colle');
    expect(list.toBuy.single.isFree, isTrue);
  });

  test('« Commandé »: orders by day, then "Tout réceptionner"', () async {
    await addSwatch('XF-64');
    await addSwatch('XF-7');
    var list = await purchaseNow();
    for (final line in list.toBuy) {
      await purchases.order(line);
    }
    // XF-7 was ordered two days earlier.
    list = await purchaseNow();
    final xf7 = list.ordered.firstWhere((l) => l.title == 'Tamiya XF-7').mark!;
    await (db.update(
      db.purchaseMarks,
    )..where((m) => m.id.equals(xf7.id))).write(
      PurchaseMarksCompanion(
        orderedAt: Value(xf7.orderedAt!.subtract(const Duration(days: 2))),
      ),
    );
    list = await purchaseNow();
    final orders = byOrderDay(list.ordered);
    expect(
      [
        for (final o in orders) [for (final l in o.lines) l.title],
      ],
      [
        ['Tamiya XF-64'],
        ['Tamiya XF-7'],
      ],
    );
    expect(orders.first.day.isAfter(orders.last.day), isTrue);

    await purchases.receiveAll([
      for (final l in list.ordered) (l, l.title == 'Tamiya XF-7' ? 3 : 1),
    ]);
    list = await purchaseNow();
    expect(list.ordered, isEmpty);
    final pots = {
      for (final e in await entries())
        if (e.stock != null) e.paint.code: e.stock!.closedCount,
    };
    expect(pots, {'XF-64': 1, 'XF-7': 3});
  });

  test(
    '"Je ne trouve pas": ordered instead, then the colour\'s paint',
    () async {
      final swatch = await addSwatch('XF-64');
      final h33 = await paintId('33');
      var list = await purchaseNow();
      await purchases.orderInstead(list.toBuy.single, h33);
      list = await purchaseNow();
      expect(list.toBuy, isEmpty);
      var line = list.ordered.single;
      expect(
        (line.title, line.insteadOf?.label),
        ('Humbrol 33', 'Tamiya XF-64'),
      );
      expect(line.swatchesToSwitch, [swatch]);
      expect(list.lineOfPaint(await paintId('XF-64')), same(line));

      // Chosen again: the first request is still the one remembered.
      await purchases.orderInstead(line, await paintId('70.951'));
      list = await purchaseNow();
      expect(list.ordered.single.insteadOf?.label, 'Tamiya XF-64');

      // Cancelled: back to the paint asked for.
      await purchases.cancelOrder(list.ordered.single.mark!);
      list = await purchaseNow();
      expect(list.toBuy.single.title, 'Tamiya XF-64');

      await purchases.orderInstead(list.toBuy.single, h33);
      list = await purchaseNow();
      line = list.ordered.single;
      await purchases.receive(
        line.mark!,
        pots: 1,
        switchSwatches: line.swatchesToSwitch,
      );
      final chosen = (await palette.watchSwatches(kitId).first).single;
      expect(
        (chosen.paintId, chosen.manualPaintId),
        (h33, await paintId('XF-64')),
      );
      list = await purchaseNow();
      expect([...list.toBuy, ...list.ordered], isEmpty);
    },
  );

  test('alternatives: matches first, then close shades by brand', () async {
    final all = await entries();
    final wanted = await entry('XF-64');
    await matchRepo.savePersonal(
      wanted.paint.id,
      await paintId('70.951'),
      MatchConfidence.close,
    );
    final matches = await matchRepo.watchMatches().first;
    final list = alternativesFor(wanted, catalog: all, matches: matches);
    expect(list.first.entry.paint.code, '70.951');
    expect(alternativeLabel(list.first), 'proche');
    final shades = list.skip(1).toList();
    expect(shades, isNotEmpty);
    expect(shades.every((a) => a.confidence == null), isTrue);
    expect(alternativeLabel(shades.first), 'teinte voisine');
    // Never the same brand; at most two shades per brand.
    expect(list.any((a) => a.entry.brand.id == wanted.brand.id), isFalse);
    final perBrand = <int, int>{};
    for (final a in shades) {
      perBrand.update(a.entry.brand.id, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(perBrand.values.every((n) => n <= 2), isTrue);

    // Only the brands ticked.
    final vallejo = (await entry('70.951')).brand.id;
    final onlyVallejo = alternativesFor(
      wanted,
      catalog: all,
      matches: matches,
      brandIds: {vallejo},
    );
    expect(onlyVallejo.every((a) => a.entry.brand.id == vallejo), isTrue);
  });

  test('the list for the phone, in Markdown and PDF', () async {
    await addSwatch('XF-64');
    await addSwatch('XF-7');
    await purchases.addFree(label: 'Apprêt gris', note: 'pour le stock');
    var list = await purchaseNow();
    await purchases.order(
      list.toBuy.firstWhere((l) => l.title == 'Tamiya XF-7'),
    );
    list = await purchaseNow();
    final all = await entries();
    final matches = await matchRepo.watchMatches().first;
    expect(
      [for (final g in byBrand(list.toBuy)) g.name],
      ['Tamiya', 'Consommables'],
    );
    List<Alternative> alternatives(PurchaseLine l) => l.paint == null
        ? const []
        : alternativesFor(
            l.paint!,
            catalog: all,
            matches: matches,
            nearPerBrand: 1,
          ).take(4).toList();
    final doc = shoppingDocument(
      toBuy: list.toBuy,
      alternatives: alternatives,
      date: DateTime(2026, 12, 6),
    );

    final md = exportMarkdown(doc);
    expect(
      md,
      startsWith('# Liste d’achats\n\nScaleShade · 06/12/2026 · 2 articles\n'),
    );
    expect(
      md,
      contains(
        '## Tamiya\n\n- [ ] **XF-64** Tamiya · Red Brown\n'
        '  - Pour : Audi R8\n  - Si introuvable : ',
      ),
    );
    expect(
      md,
      contains(
        '## Consommables\n\n- [ ] **Apprêt gris**\n'
        '  - Article libre\n  - pour le stock\n',
      ),
    );
    // Only what is to buy: never the articles already ordered.
    expect(md, isNot(contains('XF-7')));
    expect(md, isNot(contains('commandé')));

    pw.Font font(String name) => pw.Font.ttf(
      File('assets/fonts/$name.ttf').readAsBytesSync().buffer.asByteData(),
    );
    final pdf = await exportPdf(
      doc,
      regular: font('Inter-400'),
      bold: font('Inter-600'),
    );
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  test('markdown table: escaped cells, padded rows', () {
    expect(
      markdownTable(
        ['Code', 'Nom'],
        [
          ['XF|1', 'Flat *Black*'],
          ['33'],
        ],
      ),
      '| Code | Nom |\n| --- | --- |\n| XF\\|1 | Flat \\*Black\\* |\n| 33 |  |',
    );
  });

  test(
    'lot 12: a step blocked by a paint to buy, ordered, then received',
    () async {
      final pageId = await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kitId,
              pageNumber: 1,
              imagePath: 'p1.jpg',
            ),
          );
      await StepRepository(db)
          .addStep(kitId, pageId, (left: 0, top: 0, width: 1, height: 1));
      final step = (await StepRepository(
        db,
      ).watchSteps(kitId).first).single.step.id;
      final swatch = await addSwatch('XF-64');
      await PlacementRepository(db).addPlacement(
        kitId: kitId,
        stepId: step,
        pageId: pageId,
        swatchId: swatch,
        partReference: 'A1',
        x: 0.5,
        y: 0.5,
      );

      Future<(KitProgress, PurchaseList)> now() async {
        final container = ProviderContainer(
          overrides: [databaseProvider.overrideWithValue(db)],
        );
        final progress = container.listen(
          kitProgressProvider(kitId),
          (_, _) {},
        );
        final list = container.listen(purchaseListProvider, (_, _) {});
        final scheme = container.listen(
          resolvedSchemeProvider(kitId),
          (_, _) {},
        );
        try {
          for (var i = 0; i < 400; i++) {
            if (list.read() != null &&
                scheme.read() != null &&
                progress.read().placedCount > 0) {
              break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
          return (progress.read(), list.read()!);
        } finally {
          container.dispose();
        }
      }

      var (progress, list) = await now();
      expect(progress.blockedBy(step), hasLength(1));
      await purchases.order(list.toBuy.single);
      (progress, list) = await now();
      // Ordered: still blocked, shown « commandée ».
      expect(progress.blockedBy(step), hasLength(1));
      expect(list.lineOfPaint(await paintId('XF-64'))!.isOrdered, isTrue);
      await purchases.receive(list.ordered.single.mark!, pots: 1);
      (progress, list) = await now();
      expect(progress.blockedBy(step), isEmpty);
      expect(progress.readyToMount(step), isFalse); // A1 still to paint
    },
  );
}
