import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/export/markdown.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/catalog/match_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/palette_review.dart';
import 'package:scaleshade/features/palette/scheme.dart';
import 'package:scaleshade/features/shopping/shopping_list.dart';
import 'package:scaleshade/features/shopping/shopping_pdf.dart';
import 'package:scaleshade/features/shopping/shopping_repository.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';

void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late StockRepository stock;
  late MatchRepository matchRepo;
  late PaletteRepository palette;
  late ShoppingRepository shopping;
  late KitRepository kits;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    stock = StockRepository(db);
    matchRepo = MatchRepository(db);
    palette = PaletteRepository(db);
    shopping = ShoppingRepository(db);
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

  Future<List<ShoppingLine>> lines() async => shoppingLines(
    await shopping.watchItems().first,
    {for (final e in await entries()) e.paint.id: e},
    {for (final k in await kits.watchKits().first) k.id: k},
  );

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
      await stock.addPots(
        paintId: await paintId('XF-62'),
        count: 1,
        openCount: 0,
        isUsual: false,
      );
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

  test('lines: kit origin, pots by hand, gone once bought', () async {
    final xf64 = await paintId('XF-64');
    final white = await paintId('70.951');
    expect(await palette.addToShoppingList([xf64], kitId: kitId), 1);
    expect(await palette.addToShoppingList([xf64], kitId: kitId), 0);
    await stock.addToShoppingList(white);
    await shopping.addByHand(white);
    await shopping.addByHand(await paintId('33'));

    var list = await lines();
    expect(
      {for (final l in list) l.entry.paint.code: (l.origin, l.item.potCount)},
      {
        'XF-64': ('Bilan · Audi R8', 1),
        '70.951': ('Racheter · stock à 0', 2),
        '33': ('Ajout manuel', 1),
      },
    );
    expect(
      [for (final g in byBrand(list)) g.brand.name],
      ['Humbrol', 'Tamiya', 'Vallejo'],
    );

    // A usual colour with pots left: no reserve pot any more.
    await stock.addPots(paintId: white, count: 1, openCount: 1, isUsual: true);
    list = await lines();
    expect(list.map((l) => l.entry.paint.code), isNot(contains('70.951')));

    // The kit deleted: the line stays, without its kit.
    await kits.deleteKit(kitId);
    list = await lines();
    expect(
      list.firstWhere((l) => l.entry.paint.code == 'XF-64').origin,
      'Bilan d’une maquette',
    );
  });

  test('"Je ne trouve pas": the line asks for the paint chosen', () async {
    final xf64 = await paintId('XF-64');
    final xf62 = await paintId('XF-62');
    final h33 = await paintId('33');
    await palette.addToShoppingList([xf64], kitId: kitId);
    var item = (await shopping.watchItems().first).single;
    await shopping.replacePaint(item, h33);
    item = (await shopping.watchItems().first).single;
    expect((item.paintId, item.replacesPaintId), (h33, xf64));
    expect(
      (await lines()).single.origin,
      'Bilan · Audi R8 · remplace Tamiya XF-64',
    );
    // Replaced again: the first request is still the one remembered.
    await shopping.replacePaint(item, xf62);
    item = (await shopping.watchItems().first).single;
    expect((item.paintId, item.replacesPaintId), (xf62, xf64));

    // Onto a paint already on the list: the pots join it.
    await shopping.addByHand(h33);
    await shopping.replacePaint(item, h33);
    final items = await shopping.watchItems().first;
    expect(items.single.paintId, h33);
    expect(items.single.potCount, 2);

    // Bought: the line goes.
    await stock.addPots(paintId: h33, count: 2, openCount: 0, isUsual: false);
    expect(await shopping.watchItems().first, isEmpty);
  });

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
    await palette.addToShoppingList([await paintId('XF-64')], kitId: kitId);
    await shopping.addByHand(await paintId('33'));
    final all = await entries();
    final matches = await matchRepo.watchMatches().first;
    final groups = byBrand(await lines());
    List<Alternative> alternatives(ShoppingLine l) => alternativesFor(
      l.entry,
      catalog: all,
      matches: matches,
      nearPerBrand: 1,
    ).take(4).toList();

    final md = shoppingMarkdown(groups, alternatives, DateTime(2026, 12, 6));
    expect(
      md,
      startsWith('# Liste d’achats\n\nScaleShade · 06/12/2026 · 2 pots\n'),
    );
    expect(md, contains('## Tamiya\n\n- [ ] **XF-64** Red Brown · 1 pot\n'));
    expect(md, contains('  - Si introuvable : '));

    pw.Font font(String name) => pw.Font.ttf(
      File('assets/fonts/$name.ttf').readAsBytesSync().buffer.asByteData(),
    );
    final pdf = await shoppingPdf(
      groups: groups,
      alternatives: alternatives,
      date: DateTime(2026, 12, 6),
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
}
