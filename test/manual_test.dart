import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/manual/annotations.dart';
import 'package:scaleshade/features/manual/manual_repository.dart';
import 'package:scaleshade/features/manual/page_images.dart';

void main() {
  group('annotations', () {
    const pen = Stroke(
      tool: StrokeTool.pen,
      color: 0xFFD32F2F,
      width: 0.003,
      points: [Offset(0.1, 0.1), Offset(0.5, 0.1)],
    );
    const highlight = Stroke(
      tool: StrokeTool.highlighter,
      color: 0x59F2C200,
      width: 0.018,
      points: [Offset(0.2, 0.8)],
    );

    test('strokes survive a round trip through JSON', () {
      final json = encodeStrokes([pen, highlight]);
      final back = decodeStrokes(json);
      expect(back, hasLength(2));
      expect(back.first.tool, StrokeTool.pen);
      expect(back.first.color, 0xFFD32F2F);
      expect(back.first.points, pen.points);
      expect(back.last.points.single, const Offset(0.2, 0.8));
      expect(encodeStrokes(const []), isNull);
    });

    test('an unreadable layer gives no strokes instead of a crash', () {
      expect(decodeStrokes('not json'), isEmpty);
      expect(decodeStrokes('{"strokes": 3}'), isEmpty);
      expect(decodeStrokes(null), isEmpty);
    });

    test('the eraser removes only the strokes it touches', () {
      final left = eraseAt(
        [pen, highlight],
        const Offset(0.3, 0.105),
        0.012,
        aspectRatio: 0.7,
      );
      expect(left, [highlight]);
      expect(eraseAt([pen], const Offset(0.3, 0.5), 0.012, aspectRatio: 0.7), [
        pen,
      ]);
    });
  });

  group('note width', () {
    test('a stroke keeps its width on screen whatever the zoom', () {
      expect(screenWidthOf(StrokeTool.pen), 3);
      expect(screenWidthOf(StrokeTool.highlighter), 18);
      const pen = Stroke(
        tool: StrokeTool.pen,
        color: 0xFFD32F2F,
        width: 0.003,
        points: [Offset(0.1, 0.1), Offset(0.5, 0.1)],
      );
      // Out of reach with its stored width, reached with the drawn one.
      expect(eraseAt([pen], const Offset(0.3, 0.13), 0.001, aspectRatio: 0.7), [
        pen,
      ]);
      expect(
        eraseAt(
          [pen],
          const Offset(0.3, 0.13),
          0.001,
          aspectRatio: 0.7,
          widthOf: (_) => 0.1,
        ),
        isEmpty,
      );
    });
  });

  group('manual pages', () {
    late AppDatabase db;
    late ManualRepository repo;
    late int kitId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = ManualRepository(db);
      kitId = await db
          .into(db.kits)
          .insert(
            KitsCompanion.insert(
              name: 'Kit',
              manufacturer: '',
              reference: '',
              scale: '',
            ),
          );
    });
    tearDown(() => db.close());

    Future<List<ManualPage>> pages() => repo.watchPages(kitId).first;
    List<String> paths(List<ManualPage> list) => [
      for (final p in list) p.imagePath,
    ];

    test('pages are numbered in order, reordered and renumbered', () async {
      await repo.addPages(kitId, [
        (path: 'a.jpg', width: 100, height: 140),
        (path: 'b.jpg', width: 100, height: 140),
      ]);
      await repo.addPages(kitId, [(path: 'c.jpg', width: 140, height: 100)]);
      var list = await pages();
      expect(paths(list), ['a.jpg', 'b.jpg', 'c.jpg']);
      expect([for (final p in list) p.pageNumber], [1, 2, 3]);

      await repo.reorder(kitId, [list[2].id, list[0].id, list[1].id]);
      list = await pages();
      expect(paths(list), ['c.jpg', 'a.jpg', 'b.jpg']);

      await repo.deletePage(list[1]);
      list = await pages();
      expect(paths(list), ['c.jpg', 'b.jpg']);
      expect([for (final p in list) p.pageNumber], [1, 2]);
    });

    test('a duplicated page comes right after the original', () async {
      await repo.addPages(kitId, [
        (path: 'a.jpg', width: 100, height: 140),
        (path: 'b.jpg', width: 100, height: 140),
      ]);
      var list = await pages();
      await repo.saveAnnotations(list.first.id, '{"v":1,"strokes":[]}');
      list = await pages();

      final copyId = await repo.duplicatePage(list.first, imagePath: 'a2.jpg');
      list = await pages();
      expect(paths(list), ['a.jpg', 'a2.jpg', 'b.jpg']);
      expect([for (final p in list) p.pageNumber], [1, 2, 3]);
      final copy = list[1];
      expect(copy.id, copyId);
      expect((copy.imageWidth, copy.imageHeight), (100, 140));
      expect(copy.annotations, list.first.annotations);
    });

    test('resetting the manual deletes all its pages', () async {
      await repo.addPages(kitId, [
        (path: 'a.jpg', width: 100, height: 140),
        (path: 'b.jpg', width: 100, height: 140),
      ]);
      await repo.deleteAllPages(kitId);
      expect(await pages(), isEmpty);

      // Importing again starts at page 1.
      await repo.addPages(kitId, [(path: 'c.jpg', width: 100, height: 140)]);
      expect((await pages()).single.pageNumber, 1);
    });

    test('a new image after cropping clears the annotations', () async {
      final id = (await repo.addPages(kitId, [
        (path: 'a.jpg', width: 100, height: 140),
      ])).single;
      await repo.saveAnnotations(id, '{"v":1,"strokes":[]}');
      expect((await pages()).single.annotations, isNotNull);

      await repo.replaceImage(id, path: 'b.jpg', width: 50, height: 70);
      final page = (await pages()).single;
      expect(page.imagePath, 'b.jpg');
      expect((page.imageWidth, page.imageHeight), (50, 70));
      expect(page.annotations, isNull);
    });
  });

  group('page images', () {
    final source = img.encodePng(img.Image(width: 100, height: 50));

    test('a page is re-encoded as JPEG with its size', () async {
      final page = await normalizePage(source);
      expect((page.width, page.height), (100, 50));
      expect(img.decodeJpg(page.bytes), isNotNull);
    });

    test('rotating then cropping keeps the chosen part', () async {
      final page = await cropPage(
        source,
        quarterTurns: 1,
        left: 0,
        top: 0.5,
        width: 0.5,
        height: 0.5,
      );
      // 100 x 50 turned a quarter is 50 x 100; half of each side is kept.
      expect((page.width, page.height), (25, 50));
    });
  });
}
