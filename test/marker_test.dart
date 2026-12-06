import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/markers/marker_repository.dart';

void main() {
  test('the reading proposes step numbers, colour codes, part labels', () {
    final json = jsonEncode({
      'stepMarks': [
        {
          'number': 3,
          'box': [0.1, 0.1, 0.03, 0.03],
        },
      ],
      'frames': [
        [0, 0, 0.5, 0.5],
      ],
      'codeMarks': [
        {
          'code': 'C28',
          'box': [0.4, 0.4, 0.02, 0.01],
        },
      ],
      'partLabels': [
        [0.45, 0.4, 0.02, 0.01],
      ],
    });
    // Platz: the frames are not step frames.
    expect(
      [for (final m in proposedMarkers(json)) m.kind],
      [MarkerKind.stepNumber, MarkerKind.colourMarker, MarkerKind.partLabel],
    );
    final revell = jsonEncode({...jsonDecode(json), 'profile': 'Revell'});
    expect(
      proposedMarkers(revell).map((m) => m.kind),
      contains(MarkerKind.stepFrame),
    );
    expect(proposedMarkers('{}'), isEmpty);
  });

  late AppDatabase db;
  late MarkerRepository repo;
  late int pageId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = MarkerRepository(db);
    final kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: '24004',
      scale: '1/24',
      status: KitStatus.inProgress,
    );
    pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 3,
            imagePath: 'p3.jpg',
          ),
        );
    await db
        .into(db.pageReadings)
        .insert(
          PageReadingsCompanion.insert(
            pageId: pageId,
            resultJson: jsonEncode({
              'codeMarks': [
                {
                  'code': 'C28',
                  'box': [0.4, 0.4, 0.02, 0.01],
                },
                {
                  'code': 'C33',
                  'box': [0.6, 0.6, 0.02, 0.01],
                },
              ],
              'partLabels': [
                [0.45, 0.4, 0.02, 0.01],
              ],
            }),
          ),
        );
  });
  tearDown(() => db.close());

  Future<List<PageMarker>> markers() => repo.watchMarkers(pageId).first;
  Future<ManualPage> page() => (db.select(
    db.manualPages,
  )..where((p) => p.id.equals(pageId))).getSingle();

  test('proposed once, then Eric checks them', () async {
    expect(await repo.propose(pageId), 3);
    // A page that has markers is not proposed again.
    expect(await repo.propose(pageId), 0);
    var list = await markers();
    expect(list.every((m) => m.isProposed), isTrue);

    // Moving or changing the kind of a proposal makes it Eric's.
    await repo.move(list[0].id, (
      left: 0.41,
      top: 0.4,
      width: 0.02,
      height: 0.01,
    ));
    await repo.setKind(list[1].id, MarkerKind.decalMarker);
    list = await markers();
    expect([for (final m in list) m.isProposed], [false, false, true]);
    expect(list[0].left, 0.41);
    expect(list[1].kind, MarkerKind.decalMarker);

    // Not checked while a proposal is left.
    await expectLater(
      repo.setVerified(pageId, true),
      throwsA(isA<ProposedMarkersLeft>().having((e) => e.count, 'count', 1)),
    );
    expect((await page()).verifiedAt, isNull);

    await repo.validate([list[2].id]);
    await repo.add(pageId, MarkerKind.stepNumber, (
      left: 0.05,
      top: 0.05,
      width: 0.03,
      height: 0.03,
    ));
    await repo.setVerified(pageId, true);
    expect((await page()).verifiedAt, isNotNull);
    await repo.setVerified(pageId, false);
    expect((await page()).verifiedAt, isNull);
  });

  test('a checked page gets no proposals; undo puts a box back', () async {
    await repo.setVerified(pageId, true);
    expect(await repo.propose(pageId), 0);
    await repo.setVerified(pageId, false);
    final id = await repo.add(pageId, MarkerKind.partLabel, (
      left: 0.2,
      top: 0.2,
      width: 0.02,
      height: 0.01,
    ));
    final marker = (await markers()).single;
    expect(marker.id, id);
    await repo.delete(id);
    expect(await markers(), isEmpty);
    await repo.restore(marker);
    expect((await markers()).single.kind, MarkerKind.partLabel);
    // Markers go with their page.
    await (db.delete(db.manualPages)..where((p) => p.id.equals(pageId))).go();
    expect(await db.select(db.pageMarkers).get(), isEmpty);
  });
}
