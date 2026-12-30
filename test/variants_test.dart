import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/catalog/match_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/manual/manual_repository.dart';
import 'package:scaleshade/features/needs/kit_needs.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/palette_review.dart';
import 'package:scaleshade/features/palette/scheme.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/placements/decal_repository.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/marking_steps.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/stock/decal_sheets.dart';
import 'package:scaleshade/features/stock/stock_repository.dart';
import 'package:scaleshade/core/export/export_document.dart';
import 'package:scaleshade/features/variants/comparison.dart';
import 'package:scaleshade/features/variants/sharing.dart';
import 'package:scaleshade/features/variants/variant_data.dart';
import 'package:scaleshade/features/variants/variant_repository.dart';

import 'support/schema_undo.dart';

/// Scheme variants (brick 9a): matching, touch-ups, « peinte », decals.
void main() {
  late AppDatabase db;
  late VariantRepository variants;
  late PlacementRepository placements;
  late int kitId, stepId, pageId;
  late int white, grey, red;
  late List<CatalogEntry> catalog;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    variants = VariantRepository(db);
    placements = PlacementRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Spitfire',
      manufacturer: 'Airfix',
      reference: 'A1',
      scale: '1/72',
      status: KitStatus.inProgress,
    );
    pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p.jpg',
          ),
        );
    await StepRepository(db).addStep(kitId, pageId, wholePage);
    stepId = (await db.select(db.buildSteps).getSingle()).id;
    catalog = await CatalogRepository(db).watchCatalog().first;
    final palette = PaletteRepository(db);
    white = await palette.addSwatch(
      kitId: kitId,
      manualCode: catalog[0].paint.code,
      manualPaintId: catalog[0].paint.id,
    );
    grey = await palette.addSwatch(
      kitId: kitId,
      manualCode: catalog[1].paint.code,
      manualPaintId: catalog[1].paint.id,
    );
    red = await palette.addSwatch(
      kitId: kitId,
      manualCode: catalog[2].paint.code,
      manualPaintId: catalog[2].paint.id,
      scheme: 'B',
    );
    await palette.setScheme(kitId, 'A');
  });
  tearDown(() => db.close());

  Future<int> place(
    String part,
    List<int> colours, {
    bool painted = false,
  }) async {
    final id = await placements.addPlacement(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      partReference: part,
      x: 0.5,
      y: 0.5,
    );
    for (final c in colours) {
      await placements.addColour(id, c, painted: painted);
    }
    return id;
  }

  AskedColour asked(int i) =>
      (paintId: catalog[i].paint.id, code: catalog[i].paint.code);

  Future<Kit> kit() => db.select(db.kits).getSingle();

  Future<ResolvedScheme> scheme([int? variantId]) async => resolveScheme(
    kit: await kit(),
    swatches: await db.select(db.paletteSwatches).get(),
    catalog: {
      for (final e in await CatalogRepository(db).watchCatalog().first)
        e.paint.id: e,
    },
    matches: MatchIndex.empty,
    variants: await variants.variantsOf(kitId),
    variantId: variantId,
  );

  /// The parts as a scheme shows them: « B1 » → 5a, painted or not.
  Future<Map<String, String>> parts([int? variantId]) async {
    final s = await scheme(variantId);
    final placed = await placements.watchPlacedParts(kitId).first;
    return {
      for (final p in s.colours.partsOf(placed))
        p.partLabel: [
          for (final c in p.colours)
            '${s.all[c.swatchId]!.swatch.label}${c.isPainted ? '✓' : ''}',
        ].join(' '),
    };
  }

  Future<List<PlacedSwatch>> coloursOf(String part, [int? variantId]) async {
    final s = await scheme(variantId);
    final placed = await placements.watchPlacedParts(kitId).first;
    return s.colours
        .partsOf(placed)
        .firstWhere((p) => p.partLabel == part)
        .swatches;
  }

  test('one colour for another changes every part, not the original', () async {
    await place('B1', [white]);
    await place('B2', [white, grey]);
    final v = await variants.create(kitId, 'Nuit');
    await variants.replaceColour(v, white, asked(5));

    expect(await parts(v), {'B1': '1a', 'B2': '1a 2'});
    expect(await parts(), {'B1': '1', 'B2': '1 2'});
    final s = await scheme(v);
    expect([for (final r in s.reviews) r.swatch.label], ['1a', '2']);
    expect(s.reviews.first.manualPaint!.paint.id, catalog[5].paint.id);
    // Nothing in stock: to buy, and the white no more.
    expect(
      s.summary.toBuy.map((e) => e.paint.id),
      containsAll([catalog[5].paint.id]),
    );
    expect(
      s.summary.toBuy.map((e) => e.paint.id),
      isNot(contains(catalog[0].paint.id)),
    );

    // Changed again, it keeps its number; back to the original, it goes.
    await variants.replaceColour(v, white, asked(6));
    expect(await parts(v), {'B1': '1a', 'B2': '1a 2'});
    final before = await variants.keepColour(v, white);
    expect(await parts(v), await parts());
    expect(await db.select(db.variantColours).get(), isEmpty);
    await variants.restore(before);
    expect(await parts(v), {'B1': '1a', 'B2': '1a 2'});
  });

  test('the pot follows the stock, or is chosen', () async {
    final v = await variants.create(kitId, 'Nuit');
    await variants.replaceColour(v, white, asked(5));
    expect((await scheme(v)).reviews.first.status, SwatchStatus.missing);
    await StockRepository(db).addPaintPots(catalog[5].paint.id, closed: 1);
    expect((await scheme(v)).reviews.first.status, SwatchStatus.inStock);
    await StockRepository(db).addPaintPots(catalog[7].paint.id, closed: 1);
    final colour = (await db.select(db.variantColours).getSingle()).id;
    await variants.choosePot(colour, catalog[7].paint.id);
    final review = (await scheme(v)).reviews.first;
    expect(review.paint!.paint.id, catalog[7].paint.id);
    expect(review.isChosen, isTrue);
  });

  test('two colours on the same one are one pot, painted together', () async {
    await place('B1', [white, grey]);
    final v = await variants.create(kitId, 'Uni');
    await variants.replaceBySwatch(v, white, grey);
    await variants.choose(kitId, v);
    expect(await parts(v), {'B1': '2'});
    expect((await scheme(v)).reviews, hasLength(1));

    final shown = await coloursOf('B1', v);
    await placements.setPainted([shown.single.id], true);
    expect(await parts(v), {'B1': '2✓'});
    // Both colours of the original are done.
    expect(await parts(), {'B1': '1✓ 2✓'});
  });

  test('corrections of the original show where nothing was changed', () async {
    await place('B1', [white]);
    final v = await variants.create(kitId, 'Nuit');
    await variants.replaceColour(v, white, asked(5));
    await place('B3', [white]);
    await place('B4', [grey]);
    expect(await parts(v), {'B1': '1a', 'B3': '1a', 'B4': '2'});
    final swatch = (await db.select(db.paletteSwatches).get()).firstWhere(
      (s) => s.id == grey,
    );
    await PaletteRepository(db).updateSwatch(
      swatch,
      manualCode: 'ZZ9',
      manualPaintId: null,
      scheme: null,
    );
    expect((await scheme(v)).all[grey]!.swatch.manualCode, 'ZZ9');
  });

  test('a bare part touched up counts in the needs, then goes back', () async {
    final bare = await place('B1', []);
    final v = await variants.create(kitId, 'Nuit');
    final added = await variants.addColour(v, asked(5));
    await variants.retouch(v, bare, [added], paintAfter: {added: stepId});
    expect(await parts(v), {'B1': 'V1'});
    expect(await parts(), {'B1': ''});
    final colour = (await coloursOf('B1', v)).single;
    expect(colour.paintAfterStepId, stepId);

    final s = await scheme(v);
    final needs = kitNeeds(
      scheme: s,
      extras: const [],
      catalog: {for (final e in catalog) e.paint.id: e},
      consumables: const [],
      placed: s.colours.partsOf(await placements.watchPlacedParts(kitId).first),
    );
    final line = needs.fromManual.firstWhere(
      (l) => l.paint!.paint.id == catalog[5].paint.id,
    );
    expect((line.toBuy, line.parts), (true, 1));

    await placements.setPainted([colour.id], true);
    expect(await parts(v), {'B1': 'V1✓'});

    final before = await variants.resetPlacement(v, bare);
    expect(await parts(v), {'B1': ''});
    expect(await db.select(db.variantColours).get(), isEmpty);
    await variants.restore(before);
    expect(await parts(v), {'B1': 'V1✓'});
  });

  test('a touch-up wins over the matching; « Aucune » too', () async {
    final b1 = await place('B1', [white]);
    final b2 = await place('B2', [white]);
    final v = await variants.create(kitId, 'Nuit');
    await variants.replaceColour(v, white, asked(5));
    await variants.retouch(v, b1, [white, grey]);
    await variants.retouch(v, b2, []);
    expect(await parts(v), {'B1': '1 2', 'B2': ''});
    // The white is still asked for, by the part touched up.
    expect(
      [for (final r in (await scheme(v)).reviews) r.swatch.label],
      ['1', '1a', '2'],
    );
    final placed = await placements.watchPlacedParts(kitId).first;
    final read = (await scheme(v)).colours.partsOf(placed);
    expect(read.map((p) => p.retouched), [true, true]);
  });

  test('changing scheme unticks nothing', () async {
    final b1 = await place('B1', [white, grey], painted: true);
    final b2 = await place('B2', [white, grey]);
    final v = await variants.create(kitId, 'Nuit');
    await variants.retouch(v, b1, [red]);
    await variants.retouch(v, b2, [red]);
    await variants.choose(kitId, v);
    // Painted in the original: painted here too.
    expect(await parts(v), {'B1': '3✓', 'B2': '3'});

    // Ticked here: painted in the original.
    await placements.setPainted([(await coloursOf('B2', v)).single.id], true);
    expect(await parts(), {'B1': '1✓ 2✓', 'B2': '1✓ 2✓'});
    // Unticked here: in every scheme that said so.
    await placements.setPainted([(await coloursOf('B1', v)).single.id], false);
    expect(await parts(v), {'B1': '3', 'B2': '3✓'});
    expect(await parts(), {'B1': '1 2', 'B2': '1✓ 2✓'});

    // Unticking one colour of the original leaves the part's others.
    await variants.choose(kitId, null);
    await placements.setPainted([(await coloursOf('B2')).first.id], false);
    expect(await parts(), {'B1': '1 2', 'B2': '1 2✓'});
    expect(await parts(v), {'B1': '3', 'B2': '3'});
  });

  test('a colour half painted survives a tick and its undo', () async {
    final b1 = await place('B1', [white, grey]);
    await placements.setPainted([(await coloursOf('B1')).first.id], true);
    final v = await variants.create(kitId, 'Nuit');
    await variants.retouch(v, b1, [red]);
    final id = (await coloursOf('B1', v)).single.id;
    await placements.setPainted([id], true);
    await placements.setPainted([id], false);
    expect(await parts(), {'B1': '1✓ 2'});
  });

  test('four variants at most; choosing one sets its scheme', () async {
    final first = await variants.create(kitId, 'Désert', baseScheme: 'B');
    for (final name in ['2', '3', '4']) {
      await variants.create(kitId, name);
    }
    await expectLater(
      variants.create(kitId, '5'),
      throwsA(isA<TooManyVariantsException>()),
    );
    await variants.choose(kitId, first);
    expect(((await kit()).scheme, (await kit()).activeVariantId), ('B', first));
    expect(
      [for (final r in (await scheme(first)).reviews) r.swatch.id],
      [white, grey, red],
    );
    // The manual's scheme chosen in the palette: the original again.
    await PaletteRepository(db).setScheme(kitId, 'A');
    expect((await kit()).activeVariantId, isNull);
  });

  test('deleting the active variant, and putting it back', () async {
    final b1 = await place('B1', [white]);
    final v = await variants.create(kitId, 'Nuit', baseScheme: 'B');
    await variants.replaceColour(v, white, asked(5));
    await variants.retouch(v, b1, [red]);
    await variants.choose(kitId, v);
    await placements.setPainted([(await coloursOf('B1', v)).single.id], true);
    final sheet = await DecalSheetRepository(db).addSheet((
      brand: 'Cartograf',
      reference: '1',
      scale: '',
      subject: '',
    ), kitId: kitId);
    await variants.keepSheetFor(sheet, v);
    final decal = await DecalRepository(db).placeDecal(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      sheetId: sheet,
      number: '7',
      box: (left: 0, top: 0, width: 0.1, height: 0.1),
      variantId: v,
    );
    final before = await parts(v);

    final removed = await variants.delete(v);
    expect((await kit()).activeVariantId, isNull);
    expect(await parts(), {'B1': '1✓'});
    expect(await db.select(db.variantPlacementColours).get(), isEmpty);
    expect(await db.select(db.decalPlacements).get(), isEmpty);

    await variants.restore(removed);
    expect((await kit()).activeVariantId, v);
    expect(await parts(v), before);
    expect((await db.select(db.decalPlacements).getSingle()).id, decal);
    final sheets = await db.select(db.decalSheets).get();
    expect(sheets.firstWhere((s) => s.id == sheet).variantId, v);
    expect(
      (await db.select(db.placementColours).getSingle()).isPainted,
      isFalse,
    );
  });

  test('decals: left out in a variant, its own sheet nowhere else', () async {
    final decals = DecalRepository(db);
    final other = await DecalSheetRepository(db).addSheet((
      brand: 'Eduard',
      reference: '2',
      scale: '',
      subject: '',
    ), kitId: kitId);
    Future<int> lay(int sheet, String number, {int? variantId, int? linked}) =>
        decals.placeDecal(
          kitId: kitId,
          stepId: stepId,
          pageId: pageId,
          sheetId: sheet,
          number: number,
          box: (left: 0, top: 0, width: 0.1, height: 0.1),
          variantId: variantId,
          linkedPlacementId: linked,
        );
    final box = await decals.boxSheetOf(kitId);
    final one = await lay(box, '1');
    await lay(box, '1', linked: one);
    await lay(box, '2');
    final v = await variants.create(kitId, 'Désert');
    await variants.keepSheetFor(other, v);
    await lay(other, 'X', variantId: v);
    await variants.setDecalHidden(v, one, true);

    Future<List<String>> laid([int? id]) async => [
      for (final d in (await scheme(
        id,
      )).colours.decalsOf(await decals.watchPlacedDecals(kitId).first))
        d.number,
    ];
    expect(await laid(), ['1', '1', '2']);
    expect(await laid(v), ['2', 'X']);
    await variants.setDecalHidden(v, one, false);
    expect(await laid(v), ['1', '1', '2', 'X']);

    // Back in stock, the sheet serves nobody.
    await DecalSheetRepository(db).assign(other, null);
    final sheets = await db.select(db.decalSheets).get();
    expect(sheets.firstWhere((s) => s.id == other).variantId, isNull);
  });

  group('one colour becomes several', () {
    late int v, b1, b2, b3;
    late int first, second;

    Future<Sharing> sharing() async => sharingOf(
      (await scheme(v)).colours,
      placed: await placements.watchPlacedParts(kitId).first,
      marks: await placements.watchColourMarks(kitId).first,
      stepNumbers: {
        for (final step in await db.select(db.buildSteps).get())
          step.id: step.number,
      },
    );
    Future<List<String>> left() async => [
      for (final i in (await sharing()).toShare)
        i is SharedPart ? i.placed.partLabel : 'mark',
    ];

    setUp(() async {
      b1 = await place('B1', [white]);
      b2 = await place('B2', [white, grey]);
      b3 = await place('B3', [grey]);
      v = await variants.create(kitId, 'Nuit');
      await variants.replaceColour(v, white, asked(5));
      await variants.addTarget(v, white, asked: asked(6));
      [first, second] = (await scheme(v)).colours.targetsOf(white);
    });

    test('its parts are to share out, every colour needed meanwhile', () async {
      expect(await left(), ['B1', 'B2']);
      expect((await sharing()).countOf(white), 2);
      // Only the colours it may take say so, not its grey.
      final onB2 = (await scheme(v)).colours
          .partsOf(await placements.watchPlacedParts(kitId).first)
          .firstWhere((p) => p.partLabel == 'B2');
      expect([for (final c in onB2.swatches) c.toShare], [true, true, false]);
      expect(await parts(v), {'B1': '1a 1b', 'B2': '1a 1b 2', 'B3': '2'});
      final s = await scheme(v);
      expect([for (final r in s.reviews) r.swatch.label], ['1a', '1b', '2']);
      expect(
        s.summary.toBuy.map((e) => e.paint.id),
        containsAll([catalog[5].paint.id, catalog[6].paint.id]),
      );
      // Placed later in the original: to share out too.
      await place('B4', [white]);
      expect(await left(), ['B1', 'B2', 'B4']);
    });

    test('shared out, one colour or both, ticks and timing kept', () async {
      final ids = await db.select(db.placementColours).get();
      final whiteOnB2 = ids.firstWhere(
        (c) => c.placementId == b2 && c.swatchId == white,
      );
      await placements.setPainted([whiteOnB2.id], true);
      await variants.share(v, b1, {second});
      final before = await variants.share(v, b2, {first, second});
      expect(await parts(v), {'B1': '1b', 'B2': '1a✓ 1b✓ 2', 'B3': '2'});
      expect(await left(), isEmpty);
      await variants.restore(before);
      expect(await left(), ['B2']);
      expect(await parts(), {'B1': '1', 'B2': '1✓ 2', 'B3': '2'});
    });

    test('the other colours of a part follow the matching', () async {
      await variants.share(v, b2, {first});
      final before = await variants.replaceColour(v, grey, asked(7));
      expect(before.reshared, 0);
      expect((await parts(v))['B2'], '1a 2a');
      // A second colour that becomes several: to share out again.
      final again = await variants.addTarget(v, grey, targetSwatchId: grey);
      expect(again.reshared, 1);
      expect(await left(), ['B1', 'B2', 'B3']);
      await variants.restore(again);
      expect((await parts(v))['B2'], '1a 2a');
      expect(await left(), ['B1']);
    });

    test('one taken away: its parts come back, undone at once', () async {
      await variants.addTarget(v, white, targetSwatchId: white);
      await variants.share(v, b1, {second});
      await variants.share(v, b2, {first});
      final before = await variants.removeTarget(v, white, second);
      expect(before.reshared, 1);
      expect(await left(), ['B1']);
      expect((await parts(v))['B2'], '1a 2');
      await variants.restore(before);
      expect((await parts(v))['B1'], '1b');
      expect(await left(), isEmpty);
    });

    test('a single one left applies to all; touch-ups stay', () async {
      await variants.share(v, b1, {second});
      await variants.retouch(v, b2, [second]);
      await variants.removeTarget(v, white, second);
      expect(await parts(v), {'B1': '1a', 'B2': '1b', 'B3': '2'});
      final data = (await variants.variantsOf(kitId)).single;
      expect(data.placements.single.placementId, b2);
    });

    test('one changed: the parts that took it follow', () async {
      await variants.share(v, b1, {second});
      await variants.changeTarget(v, white, second, targetSwatchId: grey);
      expect((await parts(v))['B1'], '2');
      await variants.changeTarget(v, white, grey, asked: asked(8));
      expect((await parts(v))['B1'], '1b');
      final own = (await scheme(v)).colours.targetsOf(white).last;
      expect(
        (await scheme(v)).all[own]!.manualPaint!.paint.id,
        catalog[8].paint.id,
      );
    });

    test('the original changed since: to check, kept or put back', () async {
      await variants.share(v, b1, {first});
      await variants.retouch(v, b3, [first]);
      expect((await sharing()).toCheck, isEmpty);
      await placements.addColour(b3, white);
      Future<List<String>> check() async => [
        for (final i in (await sharing()).toCheck)
          (i as SharedPart).placed.partLabel,
      ];
      expect(await check(), ['B3']);
      // A change of the matching does not hide it.
      await variants.replaceColour(v, grey, asked(9));
      expect(await check(), ['B3']);
      await variants.keepOwn(v, b3);
      expect(await check(), isEmpty);
      expect((await parts(v))['B3'], '1a');
    });

    test('marks: with their parts, or shared out alone', () async {
      final step2 = await db
          .into(db.buildSteps)
          .insert(BuildStepsCompanion.insert(kitId: kitId, number: 2));
      Future<int> mark(int step) => placements.addColourMark(
        stepId: step,
        pageId: pageId,
        swatchId: white,
        left: 0.1,
        top: 0.1,
        width: 0.02,
        height: 0.02,
      );
      final near = await mark(stepId);
      final loose = await mark(step2);
      Future<Map<int, List<int>>> marks() async {
        final shown = (await scheme(v)).colours.marksOf(
          await placements.watchColourMarks(kitId).first,
          await placements.watchPlacedParts(kitId).first,
        );
        return {
          for (final id in {for (final m in shown) m.id})
            id: [
              for (final m in shown)
                if (m.id == id) m.swatchId,
            ],
        };
      }

      expect(await left(), ['B1', 'B2', 'mark']);
      expect(await marks(), {
        near: [first, second],
        loose: [first, second],
      });
      await variants.share(v, b1, {second});
      await variants.share(v, b2, {second});
      await variants.shareMark(v, loose, first);
      expect(await left(), isEmpty);
      expect(await marks(), {
        near: [second],
        loose: [first],
      });
      await variants.addTarget(v, white, targetSwatchId: white);
      final before = await variants.removeTarget(v, white, first);
      expect(before.reshared, 1);
      expect(await left(), ['mark']);
    });

    test('painted before it is shared out: painted after', () async {
      await variants.choose(kitId, v);
      final shown = await coloursOf('B1', v);
      expect(shown.map((c) => c.id).toSet(), hasLength(1));
      expect(shown.every((c) => c.toShare), isTrue);
      await placements.setPainted([shown.first.id], true);
      expect((await parts(v))['B1'], '1a✓ 1b✓');
      await variants.share(v, b1, {first});
      expect((await parts(v))['B1'], '1a✓');
      await variants.keepColour(v, white);
      expect(await parts(v), {'B1': '1✓', 'B2': '1 2', 'B3': '2'});
    });
  });

  test('notes: one layer per variant, gone and back with it', () async {
    final manual = ManualRepository(db);
    final v = await variants.create(kitId, 'Nuit');
    final other = await variants.create(kitId, 'Jour');
    await manual.saveAnnotations(pageId, 'original');
    await manual.saveAnnotations(pageId, 'nuit', variantId: v);
    await manual.saveAnnotations(pageId, 'jour', variantId: other);
    await manual.saveAnnotations(pageId, 'nuit 2', variantId: v);
    expect(await manual.watchVariantNotes(v).first, {pageId: 'nuit 2'});

    final page = await db.select(db.manualPages).getSingle();
    expect(page.annotations, 'original');
    final copy = await manual.duplicatePage(page, imagePath: 'copy.jpg');
    expect((await manual.watchVariantNotes(v).first)[copy], 'nuit 2');

    final removed = await variants.delete(v);
    expect(await manual.watchVariantNotes(v).first, isEmpty);
    expect(await manual.watchVariantNotes(other).first, hasLength(2));
    await variants.restore(removed);
    expect(await manual.watchVariantNotes(v).first, hasLength(2));

    // A change undone leaves the notes written since.
    final before = await variants.replaceColour(v, white, asked(5));
    await manual.saveAnnotations(pageId, 'nuit 3', variantId: v);
    await variants.restore(before);
    expect((await manual.watchVariantNotes(v).first)[pageId], 'nuit 3');
    // The page cropped again: the notes no longer match.
    await manual.replaceImage(pageId, path: 'n.jpg', width: 10, height: 10);
    expect((await manual.watchVariantNotes(v).first).keys, [copy]);
    await manual.saveAnnotations(copy, null, variantId: v);
    expect(await manual.watchVariantNotes(v).first, isEmpty);
  });

  test('duplicated: everything but its sheet, then on its own', () async {
    final b1 = await place('B1', [white]);
    final b2 = await place('B2', [white, grey]);
    final b3 = await place('B3', []);
    final step2 = await db
        .into(db.buildSteps)
        .insert(BuildStepsCompanion.insert(kitId: kitId, number: 2));
    final mark = await placements.addColourMark(
      stepId: step2,
      pageId: pageId,
      swatchId: white,
      left: 0.1,
      top: 0.1,
      width: 0.02,
      height: 0.02,
    );
    final decals = DecalRepository(db);
    final sheet = await DecalSheetRepository(db).addSheet((
      brand: 'Cartograf',
      reference: '1',
      scale: '',
      subject: '',
    ), kitId: kitId);
    Future<int> lay(int sheetId, String number, {int? variantId}) =>
        decals.placeDecal(
          kitId: kitId,
          stepId: stepId,
          pageId: pageId,
          sheetId: sheetId,
          number: number,
          box: (left: 0, top: 0, width: 0.1, height: 0.1),
          variantId: variantId,
        );
    final boxed = await lay(await decals.boxSheetOf(kitId), '1');

    final v = await variants.create(kitId, 'Nuit', baseScheme: 'B');
    await variants.replaceColour(
      v,
      white,
      asked(5),
      potPaintId: catalog[9].paint.id,
    );
    await variants.addTarget(v, white, asked: asked(6));
    final [first, second] = (await scheme(v)).colours.targetsOf(white);
    await variants.share(v, b2, {second});
    await variants.shareMark(v, mark, first);
    final own = await variants.addColour(v, asked(7));
    await variants.retouch(v, b3, [own, red]);
    await variants.setDecalHidden(v, boxed, true);
    await variants.keepSheetFor(sheet, v);
    await lay(sheet, 'X', variantId: v);
    await ManualRepository(db).saveAnnotations(pageId, 'notes', variantId: v);

    final copy = await variants.duplicate(v, 'Nuit 2');
    Future<List<Object?>> read(int id) async {
      final s = await scheme(id);
      final marks = s.colours.marksOf(
        await placements.watchColourMarks(kitId).first,
        await placements.watchPlacedParts(kitId).first,
      );
      return [
        s.variant!.baseScheme,
        await parts(id),
        [for (final r in s.reviews) (r.swatch.label, r.manualPaint?.paint.id)],
        [for (final r in s.reviews) r.swatch.paintId],
        [for (final m in marks) s.all[m.swatchId]!.swatch.label],
        s.colours.data!.hiddenDecals,
        [for (final p in s.colours.data!.placements) p.origin],
        await ManualRepository(db).watchVariantNotes(id).first,
      ];
    }

    final before = await read(v);
    expect(await read(copy), before);
    expect((before[1]! as Map)['B1'], '1a 1b');
    // The sheet, one in the box, stays with the first.
    final laid = await decals.watchPlacedDecals(kitId).first;
    Future<List<String>> laidIn(int id) async => [
      for (final d in (await scheme(id)).colours.decalsOf(laid)) d.number,
    ];
    expect(await laidIn(v), ['X']);
    expect(await laidIn(copy), isEmpty);

    // Neither follows the other.
    await variants.share(copy, b1, {
      (await scheme(copy)).colours.targetsOf(white).first,
    });
    await variants.keepColour(copy, white);
    await ManualRepository(db).saveAnnotations(pageId, null, variantId: copy);
    expect(await read(v), before);
    await variants.delete(v);
    expect((await parts(copy))['B1'], '1');
    expect((await scheme(copy)).variant!.name, 'Nuit 2');

    for (final name in ['3', '4', '5']) {
      await variants.create(kitId, name);
    }
    await expectLater(
      variants.duplicate(copy, '6'),
      throwsA(isA<TooManyVariantsException>()),
    );
    expect(await variants.variantsOf(kitId), hasLength(maxVariants));
  });

  test('comparison: a row per colour, a column per variant', () async {
    await place('B1', [white]);
    final b2 = await place('B2', [grey]);
    final night = await variants.create(kitId, 'Nuit', baseScheme: 'A');
    await variants.replaceColour(night, white, asked(5));
    await variants.addTarget(night, white, asked: asked(6));
    final desert = await variants.create(kitId, 'Désert', baseScheme: 'B');
    final sand = await variants.addColour(desert, (paintId: null, code: 'a|b'));
    await variants.retouch(desert, b2, [sand]);
    final decals = DecalRepository(db);
    final sheet = await DecalSheetRepository(db).addSheet((
      brand: 'Cartograf',
      reference: '1',
      scale: '',
      subject: '',
    ), kitId: kitId);
    await variants.keepSheetFor(sheet, desert);
    final box = await decals.boxSheetOf(kitId);
    final one = await decals.placeDecal(
      kitId: kitId,
      stepId: stepId,
      pageId: pageId,
      sheetId: box,
      number: '1',
      box: (left: 0, top: 0, width: 0.1, height: 0.1),
    );
    await variants.setDecalHidden(desert, one, true);

    Future<ComparedScheme> compared(int id) async {
      final s = await scheme(id);
      return (
        scheme: s,
        sharing: sharingOf(
          s.colours,
          placed: await placements.watchPlacedParts(kitId).first,
          marks: const [],
          stepNumbers: {stepId: 1},
        ),
      );
    }

    final result = compareSchemes(
      original: await scheme(),
      variants: [await compared(night), await compared(desert)],
      sheets: await decals.watchSheets(kitId).first,
      decals: await decals.watchPlacedDecals(kitId).first,
    );
    String text(ComparedCell? c) => c == null
        ? '—'
        : c.unchanged
        ? '='
        : '${[for (final r in c.colours) r.swatch.label].join(' ')}'
              '${c.toShare > 0 ? ' (${c.toShare})' : ''}';
    expect(
      [
        for (final r in result.rows)
          '${r.label} ${r.inOriginal} ${r.cells.map(text).join(', ')}',
      ],
      ['1 true 1a 1b (1), =', '2 true =, =', '3 false —, =', 'V1 false —, V1'],
    );
    expect(result.originalSheets, 'Boîte');
    expect(result.variantSheets, ['Boîte', 'Cartograf 1']);

    final markdown = exportMarkdown(
      comparisonDocument(result, date: DateTime(2026, 12, 30)),
    );
    final table = markdown.split('\n').where((l) => l.startsWith('|')).toList();
    expect(table, hasLength(2 + 4 + 1));
    expect(
      table.first,
      '| N° | Original · schéma A | Nuit · schéma A | Désert · schéma B |',
    );
    expect(table[2], contains('1 à répartir'));
    expect(table[2], contains('(manquante)'));
    expect(table[4], contains('(schéma B)'));
    expect(table[5], contains(r'A\|B'));
    expect(table.last, '| Planche(s) | Boîte | Boîte | Cartograf 1 |');
  });

  test('36 → 37: a touch-up made before is not to check', () async {
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    final b1 = await place('B1', [white, grey]);
    final bare = await place('B2', []);
    final v = await variants.create(kitId, 'Nuit');
    await variants.retouch(v, b1, [red]);
    await variants.retouch(v, bare, [white, red]);
    await undoVersion37(db);
    await db.customStatement('PRAGMA user_version = 36');
    await db.customStatement("VACUUM INTO '${file.path}'");
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    variants = VariantRepository(db);
    placements = PlacementRepository(db);
    final placed = await placements.watchPlacedParts(kitId).first;
    var colours = (await scheme(v)).colours;
    expect(await parts(v), {'B1': '3', 'B2': '1 3'});
    expect(placed.map(colours.isToCheck), [false, false]);
    await placements.addColour(bare, grey);
    colours = (await scheme(v)).colours;
    expect(
      (await placements.watchPlacedParts(kitId).first).map(colours.isToCheck),
      [false, true],
    );
  });

  test('35 → 36: the kits keep everything, without variants', () async {
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var fileDb = AppDatabase(NativeDatabase(file));
    final kit = await KitRepository(fileDb).addKit(
      name: 'Shelby',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    await PaletteRepository(fileDb).addSwatch(kitId: kit, manualCode: '302');
    await PartsRepository(fileDb).ensurePart(kit, '13');
    await undoVersion36(fileDb);
    await fileDb.customStatement('PRAGMA user_version = 35');
    await fileDb.close();

    fileDb = AppDatabase(NativeDatabase(file));
    addTearDown(() => fileDb.close());
    expect(
      (await fileDb.select(fileDb.kits).getSingle()).activeVariantId,
      null,
    );
    expect(await fileDb.select(fileDb.decalSheets).get(), hasLength(1));
    final repository = VariantRepository(fileDb);
    final v = await repository.create(kit, 'Nuit');
    final swatch = (await fileDb.select(fileDb.paletteSwatches).getSingle()).id;
    await repository.replaceColour(v, swatch, (paintId: null, code: 'mix'));
    await repository.choose(kit, v);
    expect(
      (await repository.variantsOf(kit)).single.colours.single.manualCode,
      'MIX',
    );
    await KitRepository(fileDb).deleteKit(kit);
    expect(await fileDb.select(fileDb.variantColours).get(), isEmpty);
  });
}
