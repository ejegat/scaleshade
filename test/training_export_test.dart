import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/markers/marker_repository.dart';
import 'package:scaleshade/features/markers/training_export.dart';

PageMarker _marker(
  MarkerKind kind,
  double left,
  double top,
  double width,
  double height, {
  bool proposed = false,
}) => PageMarker(
  id: 0,
  pageId: 1,
  kind: kind,
  left: left,
  top: top,
  width: width,
  height: height,
  isProposed: proposed,
);

void main() {
  test('label lines: centre and size, clipped, no proposed box', () {
    expect(
      yoloLabels([
        _marker(MarkerKind.colourMarker, 0.4, 0.2, 0.02, 0.01),
        _marker(MarkerKind.stepNumber, 0.1, 0.1, 0.03, 0.03, proposed: true),
        // Half out of the page: only the part on it.
        _marker(MarkerKind.subassembly, 0.98, 0.5, 0.04, 0.02),
        // Out of the page: left out.
        _marker(MarkerKind.partLabel, 1.2, 0.5, 0.04, 0.02),
      ]),
      '3 0.410000 0.205000 0.020000 0.010000\n'
      '6 0.990000 0.510000 0.020000 0.020000\n',
    );
    expect(yoloLabels(const []), '');
    expect(yoloClassNames, hasLength(MarkerKind.values.length));
    expect(yoloDataYaml(), contains('  3: colour_marker\n'));
  });

  late Directory dir;
  late AppDatabase db;
  late PhotoStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('scaleshade_export');
    db = AppDatabase(NativeDatabase.memory());
    store = PhotoStore(Directory('${dir.path}/store'));
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<int> addPage(int kitId, int number, {bool image = true}) async {
    final path = 'manual_pages/kit_$kitId/p$number.jpg';
    if (image) {
      store.fileOf(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync([0xFF, 0xD8, number, 0xFF, 0xD9]);
    }
    return db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: number,
            imagePath: path,
          ),
        );
  }

  test('only checked pages, only checked boxes, in the YOLO layout', () async {
    final markers = MarkerRepository(db);
    final kits = KitRepository(db);
    final audi = await kits.addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24004',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    final shelby = await kits.addKit(
      name: 'Shelby GT 350 H',
      manufacturer: 'Revell',
      reference: '07242',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    expect(await exportTrainingData(db: db, store: store, folder: dir), isNull);

    final p3 = await addPage(audi, 3);
    final p4 = await addPage(audi, 4);
    final s6 = await addPage(shelby, 6);
    final missing = await addPage(shelby, 7, image: false);
    await markers.add(p3, MarkerKind.colourMarker, (
      left: 0.4,
      top: 0.2,
      width: 0.02,
      height: 0.01,
    ));
    await markers.add(p3, MarkerKind.partLabel, (
      left: 0.45,
      top: 0.2,
      width: 0.03,
      height: 0.01,
    ));
    // Page 4 has a proposal left: not checked, not exported.
    await db
        .into(db.pageMarkers)
        .insert(
          PageMarkersCompanion.insert(
            pageId: p4,
            kind: MarkerKind.stepNumber,
            left: 0.1,
            top: 0.1,
            width: 0.03,
            height: 0.03,
            isProposed: const Value(true),
          ),
        );
    await markers.add(s6, MarkerKind.stepFrame, (
      left: 0,
      top: 0,
      width: 0.5,
      height: 0.5,
    ));
    for (final page in [p3, s6, missing]) {
      await markers.setVerified(page, true);
    }
    expect(await countVerifiedPages(db), 3);

    final summary = (await exportTrainingData(
      db: db,
      store: store,
      folder: dir,
      now: DateTime(2026, 12, 6),
    ))!;
    expect(summary.file.path, endsWith('scaleshade_reperes_2026-12-06.zip'));
    expect((summary.pages, summary.boxes, summary.kits), (2, 3, 2));

    final zip = ZipDecoder().decodeBytes(summary.file.readAsBytesSync());
    String text(String name) => utf8.decode(zip.findFile(name)!.content);
    expect([for (final f in zip.files) f.name]..sort(), [
      'data.yaml',
      'images/k${audi}_PN24004_p03.jpg',
      'images/k${shelby}_07242_p06.jpg',
      'labels/k${audi}_PN24004_p03.txt',
      'labels/k${shelby}_07242_p06.txt',
      'pages.csv',
    ]);
    expect(zip.findFile('images/k${audi}_PN24004_p03.jpg')!.content, [
      0xFF,
      0xD8,
      3,
      0xFF,
      0xD9,
    ]);
    expect(
      text('labels/k${shelby}_07242_p06.txt'),
      '1 0.250000 0.250000 0.500000 0.500000\n',
    );
    expect('\n'.allMatches(text('labels/k${audi}_PN24004_p03.txt')).length, 2);
    final csv = text('pages.csv').trim().split('\n');
    expect(csv, hasLength(3));
    expect(csv[1], startsWith('k${audi}_PN24004_p03.jpg;Audi R8;Nunu Model;'));
    expect(csv[1], endsWith(';2'));
  });
}
