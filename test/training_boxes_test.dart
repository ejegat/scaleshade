import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/markers/training_boxes.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('overlap ratio', () {
    const a = (left: 0.0, top: 0.0, width: 0.2, height: 0.2);
    expect(overlapRatio(a, a), 1);
    expect(
      overlapRatio(a, (left: 0.1, top: 0.0, width: 0.2, height: 0.2)),
      closeTo(1 / 3, 1e-9),
    );
    expect(overlapRatio(a, (left: 0.5, top: 0.5, width: 0.1, height: 0.1)), 0);
  });

  test('a page is ready when its entries are checked and boxed', () async {
    final kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24004',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    Future<int> page(int number) => db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: number,
            imagePath: 'p$number.jpg',
          ),
        );
    final p3 = await page(3);
    final p4 = await page(4);
    final p5 = await page(5);
    Future<int> step(int number) => db
        .into(db.buildSteps)
        .insert(BuildStepsCompanion.insert(kitId: kitId, number: number));
    final s1 = await step(1);
    // Step 2 runs over pages 3 and 4.
    final s2 = await step(2);
    Future<int> zone(int stepId, int pageId, double left) => db
        .into(db.stepZones)
        .insert(
          StepZonesCompanion.insert(
            stepId: stepId,
            pageId: pageId,
            left: left,
            top: 0,
            width: 0.5,
            height: 1,
          ),
        );
    final z1 = await zone(s1, p3, 0);
    final z2 = await zone(s2, p3, 0.5);
    final z2b = await zone(s2, p4, 0);
    final swatch = await db
        .into(db.paletteSwatches)
        .insert(
          PaletteSwatchesCompanion.insert(
            kitId: kitId,
            number: 1,
            manualCode: '33',
          ),
        );
    final part = await db
        .into(db.parts)
        .insert(
          PartsCompanion.insert(kitId: kitId, number: 12, reference: 'C12'),
        );
    await db
        .into(db.colourMarks)
        .insert(
          ColourMarksCompanion.insert(
            stepId: s1,
            pageId: p3,
            swatchId: swatch,
            left: 0.2,
            top: 0.3,
            width: 0.02,
            height: 0.02,
          ),
        );
    final placement = await db
        .into(db.placements)
        .insert(
          PlacementsCompanion.insert(
            stepId: s1,
            partId: part,
            pageId: p3,
            x: 0.1,
            y: 0.3,
          ),
        );
    // Read step numbers: one in step 1, one in step 2, one outside any
    // step (left out); a code read is not an entry.
    final box = [0.05, 0.05, 0.03, 0.03];
    await db
        .into(db.pageReadings)
        .insert(
          PageReadingsCompanion.insert(
            pageId: p3,
            resultJson: jsonEncode({
              'stepMarks': [
                {'box': box},
              ],
              'codeMarks': [
                {
                  'box': [0.7, 0.7, 0.02, 0.02],
                },
              ],
            }),
          ),
        );

    var t = (await kitTraining(db, kitId))[p3]!;
    expect(t.steps, 2);
    expect(t.stepsToCheck, 2);
    expect(t.partsWithoutBox, ['C12']);
    // Step 2 starts on page 3 and its number was not read.
    expect(t.stepsWithoutNumber, [2]);
    expect(t.ready, isFalse);
    expect(
      [for (final b in t.boxes) (b.kind, b.source)],
      unorderedEquals([
        (MarkerKind.colourMarker, TrainingSource.colourMark),
        (MarkerKind.stepNumber, TrainingSource.reading),
      ]),
    );

    // Boxes drawn on the former markers screen (kept read-only).
    Future<void> drawn(MarkerKind kind, double left, double top) => db
        .into(db.pageMarkers)
        .insert(
          PageMarkersCompanion.insert(
            pageId: p3,
            kind: kind,
            left: left,
            top: top,
            width: kind == MarkerKind.stepNumber ? 0.03 : 0.02,
            height: kind == MarkerKind.stepNumber ? 0.03 : 0.02,
          ),
        );

    // Eric checks both steps, the part gets its box, he draws the number of
    // step 2, and a colour mark box that repeats the entry's.
    for (final z in [z1, z2, z2b]) {
      await (db.update(db.stepZones)..where((s) => s.id.equals(z))).write(
        const StepZonesCompanion(isVerified: Value(true)),
      );
    }
    await (db.update(
      db.placements,
    )..where((p) => p.id.equals(placement))).write(
      const PlacementsCompanion(
        labelLeft: Value(0.09),
        labelTop: Value(0.29),
        labelWidth: Value(0.03),
        labelHeight: Value(0.02),
      ),
    );
    await drawn(MarkerKind.stepNumber, 0.55, 0.05);
    await drawn(MarkerKind.colourMarker, 0.201, 0.3);

    // C12 is printed once more on the page: without a box, the page waits.
    final other = await db
        .into(db.placementLabels)
        .insert(
          PlacementLabelsCompanion.insert(
            placementId: placement,
            x: 0.3,
            y: 0.6,
          ),
        );
    expect((await kitTraining(db, kitId))[p3]!.partsWithoutBox, [
      'C12 (autre repère)',
    ]);
    await (db.update(
      db.placementLabels,
    )..where((l) => l.id.equals(other))).write(
      const PlacementLabelsCompanion(
        labelLeft: Value(0.29),
        labelTop: Value(0.59),
        labelWidth: Value(0.03),
        labelHeight: Value(0.02),
      ),
    );

    final all = await kitTraining(db, kitId);
    t = all[p3]!;
    expect(t.coveredByEntries, isTrue);
    expect(t.ready, isTrue);
    expect(t.checkedByHand, isFalse);
    expect(t.boxes, hasLength(5));
    expect(t.boxes.where((b) => b.kind == MarkerKind.partLabel), hasLength(2));
    expect(
      t.boxes.where((b) => b.kind == MarkerKind.colourMarker).single.source,
      TrainingSource.drawn,
    );
    // Page 4 holds the end of step 2: no number needed there, but no box
    // either; page 5 has nothing entered.
    expect(all[p4]!.stepsWithoutNumber, isEmpty);
    expect(all[p4]!.ready, isTrue);
    expect(all[p5]!.ready, isFalse);

    // A colour table alone on page 5: ready once no row is left to check.
    await db
        .into(db.colourTableRows)
        .insert(
          ColourTableRowsCompanion.insert(
            kitId: kitId,
            position: 1,
            code: 'C33',
            pageId: Value(p5),
            left: const Value(0.1),
            top: const Value(0.1),
            width: const Value(0.02),
            height: const Value(0.02),
            swatchId: Value(swatch),
          ),
        );
    await db
        .into(db.colourTableRows)
        .insert(
          ColourTableRowsCompanion.insert(
            kitId: kitId,
            position: 2,
            code: 'C8',
            pageId: Value(p5),
          ),
        );
    var table = (await kitTraining(db, kitId))[p5]!;
    expect((table.tableRows, table.tableRowsToCheck), (2, 1));
    expect(table.boxes.single.source, TrainingSource.colourTable);
    expect((table.counted, table.ready), (true, false));
    await (db.update(db.colourTableRows)..where((r) => r.code.equals('C8')))
        .write(ColourTableRowsCompanion(swatchId: Value(swatch)));
    table = (await kitTraining(db, kitId))[p5]!;
    expect((table.tableChecked, table.ready), (true, true));
  });

  test('a page without step nor table does not count', () async {
    final kitId = await KitRepository(db).addKit(
      name: 'Shelby',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    final cover = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'p1.jpg',
          ),
        );
    final t = (await kitTraining(db, kitId))[cover]!;
    expect((t.counted, t.ready), (false, false));
  });
}
