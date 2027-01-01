import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/utils/color_distance.dart';
import 'package:scaleshade/features/catalog/catalog_repository.dart';
import 'package:scaleshade/features/catalog/match_repository.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/palette/palette_repository.dart';
import 'package:scaleshade/features/palette/scheme.dart';
import 'package:scaleshade/features/placements/placement_repository.dart';
import 'package:scaleshade/features/steps/step_links.dart';
import 'package:scaleshade/features/steps/step_repository.dart';
import 'package:scaleshade/features/variants/variant_data.dart'
    show SwatchLabel;
import 'package:scaleshade/features/variants/variant_repository.dart';
import 'package:scaleshade/features/workbench/kept_before.dart';
import 'package:scaleshade/features/workbench/kit_progress.dart';
import 'package:scaleshade/features/workbench/session_graph.dart';
import 'package:scaleshade/features/workbench/session_plan.dart';
import 'package:scaleshade/features/workbench/session_progress.dart';
import 'package:scaleshade/features/workbench/session_suggestions.dart';
import 'package:scaleshade/features/workbench/session_tasks.dart';

import 'support/schema_undo.dart';

/// Ergonomics lot 17a: the sessions of docs/specs_seances.md §4 and §5.
void main() {
  late AppDatabase db;
  late PlacementRepository placements;
  late StepRepository steps;
  late StepLinkRepository links;
  late int kitId, pageId;
  late List<int> ids;
  late int white, alu, black;
  late Map<int, String> names;
  late List<CatalogEntry> catalog;

  /// What the plan keeps once done; null for what is left only.
  SessionMemory? memory;

  setUp(() async {
    memory = null;
    db = AppDatabase(NativeDatabase.memory());
    placements = PlacementRepository(db);
    steps = StepRepository(db);
    links = StepLinkRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Coupé GT',
      manufacturer: 'Revell',
      reference: '1',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    catalog = await CatalogRepository(db).watchCatalog().first;
    // The palette is not in light to dark order.
    Future<int> swatch(int argb) async {
      final nearest = [...catalog]
        ..sort(
          (a, b) => colorDistance(
            a.paint.color,
            argb,
          ).compareTo(colorDistance(b.paint.color, argb)),
        );
      return PaletteRepository(db).addSwatch(
        kitId: kitId,
        manualCode: nearest.first.paint.code,
        manualPaintId: nearest.first.paint.id,
      );
    }

    black = await swatch(0xFF202020);
    alu = await swatch(0xFFA0A0A0);
    white = await swatch(0xFFFFFFFF);
    names = {black: 'noir', alu: 'alu', white: 'blanc'};
  });
  tearDown(() => db.close());

  /// Id of step [number].
  int id(int number) => ids[number - 1];

  Future<void> addSteps(int count) async {
    for (var i = 0; i < count; i++) {
      await steps.addStep(kitId, pageId, (
        left: 0,
        top: i / count,
        width: 1,
        height: 1 / count,
      ));
    }
    ids = [for (final s in await steps.watchSteps(kitId).first) s.step.id];
  }

  Future<void> takes(int step, List<int> from) async {
    for (final f in from) {
      await links.addLink(
        stepId: id(step),
        fromStepId: id(f),
        pageId: pageId,
        box: (left: 0.5, top: 0.5, width: 0.04, height: 0.03),
      );
    }
  }

  /// A part of [step] in [swatch], painted before, or after step [after].
  Future<void> part(int step, int swatch, {int? after, int count = 1}) async {
    for (var i = 1; i <= count; i++) {
      final placement = await placements.addPlacement(
        kitId: kitId,
        stepId: id(step),
        pageId: pageId,
        partReference: '${names[swatch]![0].toUpperCase()}${step * 10 + i}',
        x: 0.5,
        y: 0.5,
      );
      await placements.addColour(
        placement,
        swatch,
        paintAfterStepId: after == null ? null : id(after),
      );
    }
  }

  Future<int> mark(int step, int swatch, {int? after}) async {
    final mark = await placements.addColourMark(
      stepId: id(step),
      pageId: pageId,
      swatchId: swatch,
      left: 0.1,
      top: 0.1,
      width: 0.1,
      height: 0.1,
    );
    if (after != null) {
      await (db.update(db.colourMarks)..where((m) => m.id.equals(mark))).write(
        ColourMarksCompanion(paintAfterStepId: Value(id(after))),
      );
    }
    return mark;
  }

  Future<void> done(List<int> numbers) =>
      steps.setStepsDone([for (final n in numbers) id(n)], true);

  Future<ResolvedScheme> scheme() async => resolveScheme(
    kit: await db.select(db.kits).getSingle(),
    swatches: await db.select(db.paletteSwatches).get(),
    catalog: {for (final e in catalog) e.paint.id: e},
    matches: MatchIndex.empty,
    variants: await VariantRepository(db).variantsOf(kitId),
    variantId: (await db.select(db.kits).getSingle()).activeVariantId,
  );

  Future<(KitProgress, ResolvedScheme)> read() async {
    final s = await scheme();
    final placed = await placements.watchPlacedParts(kitId).first;
    final parts = s.colours.partsOf(placed);
    return (
      KitProgress(
        steps: await steps.watchSteps(kitId).first,
        placements: [for (final p in parts) ...p.swatches],
        swatches: s.colours.swatches,
        marks: s.colours.marksOf(
          await placements.watchColourMarks(kitId).first,
          placed,
        ),
        parts: parts,
        links: await links.watchLinks(kitId).first,
      ),
      s,
    );
  }

  Future<SessionPlan> planOf() async {
    final (progress, s) = await read();
    return sessionPlanOf(progress, reviews: s.all, memory: memory);
  }

  /// « M1 noir:3,4 alu:1 », « P1 alu:1 + alu:9,10 » (ahead after the +).
  Future<List<String>> plan() async {
    final result = await planOf();
    final all = (await scheme()).all;
    String name(int? swatch) =>
        names[swatch] ?? all[swatch]?.swatch.label ?? 'autres';
    String numbers(Iterable<int> stepIds) => ({
      for (final s in stepIds) ids.indexOf(s) + 1,
    }.toList()..sort()).join(',');
    String colours(List<PaintingColour> list) => [
      for (final c in list)
        '${name(c.swatchId)}:${numbers(c.paints.map((p) => p.stepId))}',
    ].join(' ');
    return [
      for (final s in result.sessions)
        switch (s) {
          AssemblySession() =>
            'M${s.number} ${[for (final g in s.groups) '${name(g.swatchId)}:${numbers(g.steps)}'].join(' ')}',
          PaintingSession() =>
            'P${s.number} ${colours(s.due)}${s.ahead.isEmpty ? '' : ' + ${colours(s.ahead)}'}',
        },
    ];
  }

  Future<void> caseA({int count = 8}) async {
    await addSteps(count);
    await takes(2, [1]);
    await takes(5, [2, 3, 4]);
    await takes(8, [5, 6, 7]);
    await part(1, alu, after: 1);
    await part(3, black, after: 3);
    await part(4, black, after: 4);
    await part(5, black);
    await part(6, black);
    await part(7, white, after: 7);
  }

  test('A: assembly, painting light to dark, assembly', () async {
    await caseA();
    expect(await plan(), [
      // As many parts: light to dark.
      'M1 noir:3,4 blanc:7 alu:1',
      'P1 blanc:7 alu:1 noir:3,4,5,6',
      'M2 autres:2,5,6,8',
    ]);
    final first = (await planOf()).sessions.first as AssemblySession;
    expect(first.groups.first.partCount, 4);
    expect(first.groups.first.paintingNumber, 1);
  });

  test('B: a colour waits to be painted in one session', () async {
    await addSteps(4);
    await takes(2, [1]);
    await takes(4, [2, 3]);
    await part(1, alu, after: 1);
    await part(2, black, after: 2);
    await part(3, black, after: 3);
    expect(await plan(), [
      'M1 noir:3 alu:1',
      'P1 alu:1',
      'M2 noir:2',
      'P2 noir:2,3',
      'M3 autres:4',
    ]);
    final first = (await planOf()).sessions.first as AssemblySession;
    expect(first.groups.first.paintingNumber, 2);
  });

  group('C: the kit of the mockup', () {
    late int joints;
    setUp(() async {
      await caseA(count: 10);
      joints = await mark(8, black, after: 8);
      await part(9, alu);
      await part(10, alu);
    });

    test('the plan, with aluminium ahead', () async {
      expect(await plan(), [
        'M1 noir:3,4 alu:1 blanc:7',
        'P1 blanc:7 alu:1 noir:3,4,5,6 + alu:9,10',
        // All of them lead to step 8, hence to its black joints.
        'M2 noir:2,5,6,8',
        'P2 noir:8',
        'M3 autres:9,10',
      ]);
    });

    test('the mark is painted: ticked, or the next step assembled', () async {
      for (final p in await placements.watchPlacements(kitId).first) {
        await placements.setPainted([p.id], true);
      }
      await done([1, 2, 3, 4, 5, 6, 7, 8]);
      expect(await plan(), ['P1 noir:8', 'M2 autres:9,10']);
      await placements.setMarksPainted([joints], true);
      expect(await plan(), ['M1 autres:9,10']);
      await placements.setMarksPainted([joints], false);
      await done([9]);
      expect(await plan(), ['M1 autres:10']);
    });
  });

  test('a mark before assembly waits for what its step takes up', () async {
    await addSteps(3);
    await takes(3, [1, 2]);
    await mark(3, black);
    expect(await plan(), ['M1 noir:1,2', 'P1 noir:3', 'M2 autres:3']);
    // Next to a part of its colour, it only recalls that part.
    await part(3, black);
    expect(await plan(), ['M1 autres:1,2', 'P1 noir:3', 'M2 autres:3']);
  });

  test('one part fitted at two steps is painted twice', () async {
    await addSteps(2);
    for (final step in [1, 2]) {
      await placements.addPlacement(
        kitId: kitId,
        stepId: id(step),
        pageId: pageId,
        swatchId: black,
        partReference: 'A7',
        x: 0.5,
        y: 0.5,
      );
    }
    final painting = (await planOf()).sessions.first as PaintingSession;
    expect([...painting.due, ...painting.ahead].single.partCount, 2);
  });

  test('38 → 39: the marks are kept, none painted', () async {
    await addSteps(1);
    final id1 = await mark(1, black);
    final dir = await Directory.systemTemp.createTemp('scaleshade_');
    addTearDown(() => dir.delete(recursive: true));
    await undoVersion39(db);
    await db.customStatement('PRAGMA user_version = 38');
    await db.customStatement("VACUUM INTO '${dir.path}/db.sqlite'");
    await db.close();

    db = AppDatabase(NativeDatabase(File('${dir.path}/db.sqlite')));
    final kept = await db.select(db.colourMarks).getSingle();
    expect((kept.id, kept.isPainted), (id1, false));
    await PlacementRepository(db).setMarksPainted([id1], true);
    expect((await db.select(db.colourMarks).getSingle()).isPainted, isTrue);
  });

  test('a mark ticked no longer holds its step back', () async {
    await addSteps(1);
    final id1 = await mark(1, black);
    expect((await read()).$1.readyToMountSteps, isEmpty);
    await placements.setMarksPainted([id1], true);
    expect((await read()).$1.readyToMountSteps, hasLength(1));
  });

  test('what is ticked since the opening keeps its place', () async {
    await caseA(count: 10);
    await mark(8, black, after: 8);
    memory = SessionMemory()..see((await read()).$1);
    final before = await plan();
    for (final n in [3, 1, 2, 5, 8, 9]) {
      await done([n]);
      expect(await plan(), before);
    }
    for (final p in await placements.watchPlacements(kitId).first) {
      await placements.setPainted([p.id], true);
    }
    expect(await plan(), before);
    // Opened again: what is left.
    memory = SessionMemory()..see((await read()).$1);
    expect(await plan(), ['M1 autres:4,6,7,10']);
  });

  test('the tree by sessions: who waits for whom', () async {
    await caseA(count: 10);
    await part(9, alu);
    final (progress, s) = await read();
    final graph = SessionGraph(
      SessionProgress(progress, s.all, SessionMemory()),
    );
    String name(SessionNode n) => switch (n) {
      StepNode(:final stepId) => '${ids.indexOf(stepId) + 1}',
      ColourNode(:final swatchId) => names[swatchId]!,
    };
    expect(
      [for (final c in graph.columns) c.nodes.map(name).join(' ')],
      ['3 4 1 7', 'blanc alu noir', '2 5 6 8 9 10'],
    );
    // No « 1 → 2 », « 3 → 5 » nor « 7 → 8 »: the paint says it.
    expect(
      {for (final l in graph.links) '${name(l.from)} → ${name(l.to)}'},
      {
        '1 → alu', 'alu → 2', 'alu → 9', '3 → noir', '4 → noir', //
        'noir → 5', 'noir → 6', '7 → blanc', 'blanc → 8', //
        '2 → 5', '5 → 8', '6 → 8', '8 → 9', '9 → 10', //
      },
    );
  });

  group('17c: assemble first, paint after', () {
    Future<SessionProgress> sessions() async {
      final (progress, s) = await read();
      return SessionProgress(progress, s.all, memory ?? SessionMemory());
    }

    /// The offers not refused.
    Future<List<MountFirst>> offers() async {
      final s = await scheme();
      final kept = await db.select(db.keptPaintsBefore).get();
      return offersLeft(
        (await sessions()).mountFirstOffers,
        (o) => isKeptBefore(kept, o, s),
      );
    }

    /// « 1,2 in M2: 4 to 3, earlier 1,2 ».
    Future<List<String>> shown() async {
      String numbers(Iterable<int> list) => ({
        for (final s in list) ids.indexOf(s) + 1,
      }.toList()..sort()).join(',');
      return [
        for (final o in await offers())
          '${numbers(o.steps)} in M${o.sessionNumber}: ${o.sessionsBefore} to '
              '${o.sessionsAfter}, earlier ${numbers(o.advanced)}',
      ];
    }

    test('the kit of the mockup: step 6, with the first assembly', () async {
      await caseA(count: 10);
      await mark(8, black, after: 8);
      await part(9, alu);
      await part(10, alu);
      expect(await shown(), ['6 in M1: 5 to 5, earlier 6']);
      final s = await sessions();
      expect(
        s.offerText(s.mountFirstOffers.single),
        endsWith('La monter d’abord et la peindre ensuite avance son montage.'),
      );

      final offer = (await offers()).single;
      final before = await plan();
      final undo = await MountFirstRepository(db)
          .mountFirst(offer, await scheme());
      expect((await plan()).first, 'M1 noir:3,4,6 alu:1 blanc:7');
      expect(await shown(), isEmpty);
      await undo();
      expect(await plan(), before);
    });

    /// As step 11 of the Shelby: a part painted after already.
    Future<void> halfAfter() async {
      await addSteps(3);
      await takes(3, [1, 2]);
      await part(1, black, count: 2);
      await part(2, black);
      final second = (await db.select(db.placementColours).get())[1];
      await placements.setColoursPaintAfter({second.id}, id(1));
    }

    test('a part already painted after: two sessions less', () async {
      await halfAfter();
      expect(await plan(), [
        'P1 noir:1,2',
        'M2 noir:1 autres:2',
        'P2 noir:1',
        'M3 autres:3',
      ]);
      // No assembly 1 yet: offered where the step is.
      expect(await shown(), ['1 in M2: 4 to 3, earlier 1,3']);
      final s = await sessions();
      expect(
        s.offerText(s.mountFirstOffers.single),
        endsWith('3 séances au lieu de 4, 1 autre étape avance.'),
      );
      final offer = (await offers()).single;
      expect(offer.partCount, 2);
      expect(offer.colours, hasLength(1));
      await MountFirstRepository(db).mountFirst(offer, await scheme());
      expect((await plan()).first, startsWith('M1 noir:1'));
    });

    test('never with something painted, bare or of another colour', () async {
      await halfAfter();
      final colour = (await db.select(db.placementColours).get()).first;
      await placements.setPainted([colour.id], true);
      expect(await shown(), isNot(contains(startsWith('1 in'))));
      await placements.setPainted([colour.id], false);
      expect(await shown(), hasLength(1));

      final window = await placements.addPlacement(
        kitId: kitId,
        stepId: id(1),
        pageId: pageId,
        partReference: 'T1',
        x: 0.5,
        y: 0.5,
      );
      expect(await shown(), isNot(contains(startsWith('1 in'))));
      await placements.addColour(window, black);
      expect(await shown(), hasLength(1));
      await placements.setColours(window, {white});
      expect(await shown(), isNot(contains(startsWith('1 in'))));
    });

    test('a mark to paint before holds the suggestion back', () async {
      await halfAfter();
      await mark(1, white);
      expect(await shown(), isNot(contains(startsWith('1 in'))));
    });

    test('a manual in a line: never a session more', () async {
      await addSteps(3);
      for (var n = 1; n <= 3; n++) {
        await part(n, black);
      }
      for (final o in await offers()) {
        expect(o.sessionsAfter, lessThanOrEqualTo(o.sessionsBefore));
      }
      expect(await shown(), isNot(contains(startsWith('2 in'))));
    });

    test('a whole sub-assembly, then its step once refused', () async {
      await addSteps(4);
      await takes(4, [1, 3]);
      await part(1, alu, after: 1);
      await part(2, black);
      await part(3, black);
      expect((await shown()).first, '2,3 in M1: 3 to 3, earlier 2,3');
      final repository = MountFirstRepository(db);
      final undo = await repository.keepBefore(
        (await offers()).first,
        await scheme(),
      );
      expect(await shown(), ['2 in M1: 3 to 3, earlier 2']);
      await undo();
      expect((await shown()).first, startsWith('2,3 in'));

      await repository.mountFirst((await offers()).first, await scheme());
      expect(
        {
          for (final c in await db.select(db.placementColours).get())
            if (c.swatchId == black) c.paintAfterStepId,
        },
        {id(3)},
      );
    });

    test('a variant has its own answers', () async {
      await halfAfter();
      final repository = MountFirstRepository(db);
      await repository.keepBefore((await offers()).single, await scheme());
      expect(await shown(), isEmpty);

      final variants = VariantRepository(db);
      final v = await variants.create(kitId, 'Nuit');
      await variants.replaceBySwatch(v, black, white);
      await variants.choose(kitId, v);
      expect(await shown(), hasLength(1));
      final original = await db.select(db.placementColours).get();
      final before = await plan();
      final undo = await repository.mountFirst(
        (await offers()).single,
        await scheme(),
      );
      // Step 2 is now worth it too.
      expect(await shown(), ['2 in M1: 3 to 3, earlier 2']);
      expect((await plan()).first, startsWith('M1 blanc:1'));
      expect(await db.select(db.placementColours).get(), original);
      await undo();
      expect(await plan(), before);

      // Refused, then duplicated; deleted, then brought back.
      await repository.keepBefore((await offers()).single, await scheme());
      final copy = await variants.duplicate(v, 'Nuit 2');
      await variants.choose(kitId, copy);
      expect(await shown(), isEmpty);
      await variants.restore(await variants.delete(copy));
      expect(await shown(), isEmpty);
    });

    test('39 → 40: what was there is kept, nothing refused', () async {
      await halfAfter();
      final colours = await db.select(db.placementColours).get();
      final dir = await Directory.systemTemp.createTemp('scaleshade_');
      addTearDown(() => dir.delete(recursive: true));
      await undoVersion40(db);
      await db.customStatement('PRAGMA user_version = 39');
      await db.customStatement("VACUUM INTO '${dir.path}/db.sqlite'");
      await db.close();

      db = AppDatabase(NativeDatabase(File('${dir.path}/db.sqlite')));
      placements = PlacementRepository(db);
      steps = StepRepository(db);
      links = StepLinkRepository(db);
      expect(await db.select(db.placementColours).get(), colours);
      expect(await db.select(db.keptPaintsBefore).get(), isEmpty);
      await MountFirstRepository(db)
          .keepBefore((await offers()).single, await scheme());
      expect(await shown(), isEmpty);
      // Gone with its step.
      await db.delete(db.buildSteps).go();
      expect(await db.select(db.keptPaintsBefore).get(), isEmpty);
    });
  });

  test('no paint; nothing left', () async {
    await addSteps(3);
    expect(await plan(), ['M1 autres:1,2,3']);
    await done([1, 2, 3]);
    final empty = await planOf();
    expect(empty.sessions, isEmpty);
    expect(empty.loop, isEmpty);
  });

  test('everything painted already: a single assembly', () async {
    await caseA();
    for (final p in await placements.watchPlacements(kitId).first) {
      await placements.setPainted([p.id], true);
    }
    expect(await plan(), ['M1 autres:1,2,3,4,5,6,7,8']);
  });

  test('manual in a line: paint after holds the next step back', () async {
    await addSteps(4);
    await part(1, black);
    await part(2, alu, after: 2);
    await part(4, black);
    expect(await plan(), [
      'P1 noir:1 + noir:4',
      'M2 alu:1,2',
      'P2 alu:2',
      'M3 autres:3,4',
    ]);
  });

  test('a colour carried to a later step waits for it', () async {
    await addSteps(4);
    await part(1, black, after: 3);
    expect(await plan(), ['M1 noir:1,2,3', 'P1 noir:1', 'M2 autres:4']);
  });

  test('steps assembled out of order', () async {
    await addSteps(4);
    await part(1, black, after: 1);
    await done([2]);
    // 3 is reachable, as on the workbench; 1 is still to do.
    expect(await plan(), ['M1 noir:1 autres:3,4', 'P1 noir:1']);
    // Once 1 is done, its paint is due before the next step built on it.
    await done([1]);
    expect(await plan(), ['P1 noir:1', 'M2 autres:3,4']);
  });

  group('own assembly order', () {
    /// 3–4 taken up at 7; 2 is painted after.
    setUp(() async {
      await addSteps(7);
      await links.setStartsSubassembly(id(3), true);
      await takes(7, [4]);
      await part(2, black, after: 2);
      await part(5, alu, after: 5);
    });

    test('a sub-assembly moved earlier waits for nothing', () async {
      final before = await plan();
      await steps.setMountAfter(id(3), id(1));
      final (progress, _) = await read();
      expect(progress.order.isManualOrder, isFalse);
      expect(before.first, 'M1 noir:1,2 autres:3,4');
      expect(await plan(), before);
    });

    test('moved later, it waits for the step chosen', () async {
      await steps.setMountAfter(id(3), id(6));
      expect(await plan(), [
        'M1 noir:1,2',
        'P1 noir:2',
        'M2 alu:5',
        'P2 alu:5',
        'M3 autres:3,4,6,7',
      ]);
    });
  });

  test('another variant, another plan', () async {
    await addSteps(3);
    await takes(3, [1, 2]);
    await part(1, white, after: 1);
    await part(2, black, after: 2);
    expect(await plan(), [
      'M1 blanc:1 noir:2',
      'P1 blanc:1 noir:2',
      'M2 autres:3',
    ]);
    final variants = VariantRepository(db);
    final v = await variants.create(kitId, 'Nuit');
    await variants.replaceBySwatch(v, white, black);
    await variants.choose(kitId, v);
    final night = await planOf();
    final painting = night.sessions.whereType<PaintingSession>().single;
    expect(painting.due.single.partCount, 2);
    expect(
      (night.sessions.first as AssemblySession).groups.single.steps,
      hasLength(2),
    );
  });

  test('the first assembly agrees with « prêt à monter »', () async {
    await caseA(count: 10);
    Future<void> check() async {
      final (progress, s) = await read();
      final sessions = sessionPlanOf(progress, reviews: s.all).sessions;
      final first = switch (sessions.firstOrNull) {
        AssemblySession(:final steps) => steps.toSet(),
        _ => <int>{},
      };
      expect(
        {
          for (final id in first)
            if (progress.reachable(id)) id,
        },
        {for (final s in progress.readyToMountSteps) s.step.id},
      );
    }

    await check();
    for (final n in [3, 1, 2, 5, 8, 4]) {
      await done([n]);
      await check();
    }
    for (final p in await placements.watchPlacements(kitId).first) {
      await placements.setPainted([p.id], true);
      await check();
    }
  });

  group('planSessions alone', () {
    SessionPlan run(
      List<PlanStep> steps, [
      List<PlanPaint> paints = const [],
    ]) => planSessions(
      steps: steps,
      paints: paints,
      compareColours: (a, b) => a.compareTo(b),
    );

    test('a loop: the steps in it, not those it holds back', () {
      final result = run(const [
        PlanStep(1),
        PlanStep(5, waitsFor: {1, 8}),
        PlanStep(8, waitsFor: {5}),
        PlanStep(9, waitsFor: {8}),
      ]);
      expect((result.sessions.single as AssemblySession).steps, [1]);
      expect(result.loop, [5, 8]);
    });

    test('a loop through a paint', () {
      final result = run(
        const [
          PlanStep(1),
          PlanStep(2, waitsFor: {1}),
        ],
        const [
          PlanPaint(
            swatchId: 1,
            stepId: 2,
            placementId: 1,
            waitsFor: {2},
            blocks: {1},
          ),
        ],
      );
      expect(result.sessions, isEmpty);
      expect(result.loop, [1, 2]);
    });

    test('fewest sessions for a colour, as early as possible', () {
      // Three paintings held by colour 1; colour 2 can be painted from the
      // first (waited for at the third), and from the second on.
      PlanPaint paint(int swatch, int part, Set<int> waits, Set<int> blocks) =>
          PlanPaint(
            swatchId: swatch,
            stepId: part,
            placementId: part,
            waitsFor: waits,
            blocks: blocks,
          );
      final result = run(
        const [
          PlanStep(1),
          PlanStep(2, waitsFor: {1}),
          PlanStep(3, waitsFor: {2}),
          PlanStep(4, waitsFor: {3}),
        ],
        [
          paint(1, 1, {1}, {2}),
          paint(1, 2, {2}, {3}),
          paint(1, 3, {3}, {4}),
          paint(2, 4, {}, {4}),
          paint(2, 5, {2}, {}),
        ],
      );
      final paintings = result.sessions.whereType<PaintingSession>().toList();
      expect(paintings, hasLength(3));
      expect(paintings[0].ahead, isEmpty);
      expect(paintings[1].due.single.swatchId, 1);
      // Both could still wait for the third.
      expect(paintings[1].ahead.single.swatchId, 2);
      expect(paintings[1].ahead.single.partCount, 2);
      expect(paintings[2].due.single.swatchId, 1);
    });
  });
}
