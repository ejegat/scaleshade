import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/utils/color_distance.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/catalog/match_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/palette_review.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';

void main() {
  late AppDatabase db;
  late CatalogRepository catalog;
  late StockRepository stock;
  late MatchRepository matches;
  late PaletteRepository palette;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    catalog = CatalogRepository(db);
    stock = StockRepository(db);
    matches = MatchRepository(db);
    palette = PaletteRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Panzer IV',
      manufacturer: 'Tamiya',
      reference: '35378',
      scale: '1/35',
      status: KitStatus.inProgress,
    );
  });
  tearDown(() => db.close());

  Future<int> paintId(String code) async {
    final entries = await catalog.watchCatalog().first;
    return entries.firstWhere((e) => e.paint.code == code).paint.id;
  }

  Future<void> own(String code, {bool opened = false}) async {
    await stock.addPaintPots(
      await paintId(code),
      closed: opened ? 0 : 1,
      opened: opened ? 1 : 0,
    );
  }

  /// Reviews of the kit's swatches with the current stock and matches.
  Future<List<SwatchReview>> review() async {
    final entries = await catalog.watchCatalog().first;
    final byId = {for (final e in entries) e.paint.id: e};
    final index = await matches.watchMatches().first;
    final swatches = await palette.watchSwatches(kitId).first;
    return [for (final s in swatches) reviewSwatch(s, byId, index)];
  }

  Future<int> addSwatch(String code, {String? scheme}) async {
    return palette.addSwatch(
      kitId: kitId,
      manualCode: code,
      manualPaintId: await paintId(code),
      scheme: scheme,
    );
  }

  test('the manual reference in stock is proposed as is', () async {
    await own('XF-1');
    await addSwatch('XF-1');
    final r = (await review()).single;
    expect(r.status, SwatchStatus.inStock);
    expect(r.paint!.paint.code, 'XF-1');
  });

  test(
    'without the reference, the best owned equivalent is proposed',
    () async {
      await own('70.887');
      await own('70.889', opened: true);
      final xf62 = await paintId('XF-62');
      await matches.savePersonal(
        xf62,
        await paintId('70.887'),
        MatchConfidence.approximate,
      );
      // Recorded the other way round: matches work both ways.
      await matches.savePersonal(
        await paintId('70.889'),
        xf62,
        MatchConfidence.close,
      );
      await addSwatch('XF-62');

      final r = (await review()).single;
      expect(r.status, SwatchStatus.equivalent);
      expect(r.confidence, MatchConfidence.close);
      expect(r.paint!.paint.code, '70.889');
    },
  );

  test(
    'a colour with nothing in stock is missing, with the paint to buy',
    () async {
      await addSwatch('XF-64');
      final r = (await review()).single;
      expect(r.status, SwatchStatus.missing);
      expect(r.paint!.paint.code, 'XF-64');
    },
  );

  test('the proposal follows the stock', () async {
    await addSwatch('XF-63');
    expect((await review()).single.status, SwatchStatus.missing);
    await own('XF-63');
    expect((await review()).single.status, SwatchStatus.inStock);
    await stock.finishPot(await paintId('XF-63'));
    expect((await review()).single.status, SwatchStatus.missing);
  });

  test("Eric's own choice is a variant unless the paints match", () async {
    await own('70.882');
    final id = await addSwatch('XF-57');
    await palette.choosePaint(id, await paintId('70.882'));
    var r = (await review()).single;
    expect(r.status, SwatchStatus.myChoice);
    expect(r.isChosen, isTrue);

    await matches.savePersonal(
      await paintId('XF-57'),
      await paintId('70.882'),
      MatchConfidence.close,
    );
    r = (await review()).single;
    expect(r.status, SwatchStatus.equivalent);

    // Back to the automatic proposal: the match is still used.
    await palette.choosePaint(id, null);
    r = (await review()).single;
    expect(r.isChosen, isFalse);
    expect(r.status, SwatchStatus.equivalent);
  });

  test('saving a personal match again replaces its confidence', () async {
    final a = await paintId('XF-62');
    final b = await paintId('70.887');
    await matches.savePersonal(a, b, MatchConfidence.approximate);
    await matches.savePersonal(b, a, MatchConfidence.exact);
    final index = await matches.watchMatches().first;
    expect(index.of(a).single.confidence, MatchConfidence.exact);
    await matches.deletePersonal(a, b);
    expect((await matches.watchMatches().first).between(a, b), isNull);
  });

  test('deleting a swatch renumbers the others', () async {
    await addSwatch('XF-1');
    final second = await addSwatch('XF-2');
    await addSwatch('XF-3');
    final swatches = await palette.watchSwatches(kitId).first;
    await palette.deleteSwatch(swatches.firstWhere((s) => s.id == second));
    final rest = await palette.watchSwatches(kitId).first;
    expect(rest.map((s) => s.number), [1, 2]);
    expect(rest.map((s) => s.manualCode), ['XF-1', 'XF-3']);
  });

  test('schemes: common colours plus the chosen scheme', () async {
    await addSwatch('XF-1');
    await addSwatch('XF-62', scheme: 'A');
    await addSwatch('XF-57', scheme: 'B');
    final swatches = await palette.watchSwatches(kitId).first;
    expect(schemesOf(swatches, null), ['A', 'B']);
    expect(schemesOf(swatches, 'C'), ['A', 'B', 'C']);
    expect(swatchesOfScheme(swatches, 'B').map((s) => s.manualCode), [
      'XF-1',
      'XF-57',
    ]);
  });

  test('summary: counts by status and the paints to buy', () async {
    await own('XF-1');
    await addSwatch('XF-1');
    await addSwatch('XF-64');
    await addSwatch('XF-63');
    await palette.addSwatch(kitId: kitId, manualCode: 'h330');

    final summary = PaletteSummary(await review());
    expect(summary.total, 4);
    expect(summary.count(SwatchStatus.inStock), 1);
    expect(summary.count(SwatchStatus.missing), 3);
    expect(summary.missingWithoutPaint, 1);
    expect(summary.toBuy.map((e) => e.paint.code), ['XF-64', 'XF-63']);
  });

  test('a paint used as the manual colour cannot be deleted', () async {
    await addSwatch('XF-64');
    expect(
      () async => catalog.deletePaint(await paintId('XF-64')),
      throwsA(isA<PaintInUseException>()),
    );
  });

  test('nearest owned shades, closest first', () async {
    await own('70.887');
    await own('70.950');
    final entries = await catalog.watchCatalog().first;
    final olive = entries.firstWhere((e) => e.paint.code == 'XF-62');
    final near = nearestOwned(olive.paint.color, entries);
    expect(near.first.paint.code, '70.887');
    expect(near.map((e) => e.paint.code), isNot(contains('70.950')));
    expect(colorDistance(0xFF000000, 0xFF000000), 0);
    expect(lightness(0xFF000000), closeTo(0, 0.1));
    expect(lightness(0xFFFFFFFF), closeTo(100, 0.1));
  });

  // Ergonomics lot 12: what is to buy, what is only to link.

  test('to buy: an empty pot is to buy, an owned equivalent is not', () async {
    await addSwatch('XF-63');
    await own('XF-63');
    await stock.finishPot(await paintId('XF-63'));
    expect((await review()).single.toBuy, isTrue);

    await own('70.887');
    await matches.savePersonal(
      await paintId('XF-63'),
      await paintId('70.887'),
      MatchConfidence.close,
    );
    final r = (await review()).single;
    expect(r.status, SwatchStatus.equivalent);
    expect(r.toBuy, isFalse);
  });

  test('to buy: never a mix, two coats or a code without paint', () async {
    for (final code in ['302 + 378 (50/50)', '99 PUIS 731', 'C215']) {
      await palette.addSwatch(kitId: kitId, manualCode: code);
    }
    final reviews = await review();
    expect([
      for (final r in reviews) r.status,
    ], everyElement(SwatchStatus.missing));
    expect([for (final r in reviews) r.toBuy], [false, false, false]);
    expect([for (final r in reviews) r.isUnlinkedCode], [false, false, true]);
  });
}
