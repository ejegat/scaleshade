import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../steps/step_repository.dart';

/// Folder of a kit's manual pages inside the app's files folder.
String manualFolder(int kitId) => 'manual_pages/kit_$kitId';

/// Reads and writes the pages of a kit's manual.
class ManualRepository {
  const ManualRepository(this._db);

  final AppDatabase _db;

  Stream<List<ManualPage>> watchPages(int kitId) {
    return (_db.select(_db.manualPages)
          ..where((p) => p.kitId.equals(kitId))
          ..orderBy([(p) => OrderingTerm.asc(p.pageNumber)]))
        .watch();
  }

  /// Adds pages at the end of the manual, in the given order.
  Future<List<int>> addPages(
    int kitId,
    List<({String path, int width, int height})> images,
  ) {
    return _db.transaction(() async {
      final last = await _lastNumber(kitId);
      return [
        for (final (i, image) in images.indexed)
          await _db
              .into(_db.manualPages)
              .insert(
                ManualPagesCompanion.insert(
                  kitId: kitId,
                  pageNumber: last + i + 1,
                  imagePath: image.path,
                  imageWidth: Value(image.width),
                  imageHeight: Value(image.height),
                ),
              ),
      ];
    });
  }

  Future<int> _lastNumber(int kitId) async {
    final max = _db.manualPages.pageNumber.max();
    final query = _db.selectOnly(_db.manualPages)
      ..addColumns([max])
      ..where(_db.manualPages.kitId.equals(kitId));
    return (await query.getSingle()).read(max) ?? 0;
  }

  /// Puts the pages in the order of [pageIds] (numbers 1, 2, 3…).
  Future<void> reorder(int kitId, List<int> pageIds) {
    return _db.transaction(() async {
      // Page numbers are unique per kit: move them out of the way first.
      for (final (i, id) in pageIds.indexed) {
        await _setNumber(id, -(i + 1));
      }
      for (final (i, id) in pageIds.indexed) {
        await _setNumber(id, i + 1);
      }
    });
  }

  Future<void> _setNumber(int id, int number) {
    return (_db.update(_db.manualPages)..where((p) => p.id.equals(id))).write(
      ManualPagesCompanion(pageNumber: Value(number)),
    );
  }

  /// Deletes a page and renumbers the following ones. The image file is
  /// deleted by the caller.
  Future<void> deletePage(ManualPage page) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.manualPages,
      )..where((p) => p.id.equals(page.id))).go();
      final rest =
          await (_db.select(_db.manualPages)
                ..where((p) => p.kitId.equals(page.kitId))
                ..orderBy([(p) => OrderingTerm.asc(p.pageNumber)]))
              .get();
      await reorder(page.kitId, [for (final p in rest) p.id]);
      // Its step zones went with it (cascade): drop steps left empty.
      await removeEmptySteps(_db, page.kitId);
    });
  }

  /// Deletes every page of a kit's manual and its step cutting, to import
  /// it again. The image files are deleted by the caller.
  Future<void> deleteAllPages(int kitId) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.manualPages,
      )..where((p) => p.kitId.equals(kitId))).go();
      await (_db.delete(
        _db.buildSteps,
      )..where((s) => s.kitId.equals(kitId))).go();
    });
  }

  /// Inserts a copy of [page] right after it, using the image already copied
  /// to [imagePath] and the same annotations. Returns the new page's id.
  Future<int> duplicatePage(ManualPage page, {required String imagePath}) {
    return _db.transaction(() async {
      final id = await _db
          .into(_db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: page.kitId,
              pageNumber: await _lastNumber(page.kitId) + 1,
              imagePath: imagePath,
              imageWidth: Value(page.imageWidth),
              imageHeight: Value(page.imageHeight),
              annotations: Value(page.annotations),
            ),
          );
      final pages =
          await (_db.select(_db.manualPages)
                ..where(
                  (p) => p.kitId.equals(page.kitId) & p.id.equals(id).not(),
                )
                ..orderBy([(p) => OrderingTerm.asc(p.pageNumber)]))
              .get();
      final ids = [for (final p in pages) p.id];
      ids.insert(ids.indexOf(page.id) + 1, id);
      await reorder(page.kitId, ids);
      for (final n in await (_db.select(
        _db.variantNotes,
      )..where((n) => n.pageId.equals(page.id))).get()) {
        await _db.into(_db.variantNotes).insert(n.copyWith(pageId: id));
      }
      return id;
    });
  }

  /// Replaces a page's image (after cropping); its annotations and step
  /// zones no longer match and are cleared.
  Future<void> replaceImage(
    int pageId, {
    required String path,
    required int width,
    required int height,
  }) {
    return _db.transaction(() async {
      await (_db.update(
        _db.manualPages,
      )..where((p) => p.id.equals(pageId))).write(
        ManualPagesCompanion(
          imagePath: Value(path),
          imageWidth: Value(width),
          imageHeight: Value(height),
          annotations: const Value(null),
        ),
      );
      await (_db.delete(
        _db.variantNotes,
      )..where((n) => n.pageId.equals(pageId))).go();
      final page = await (_db.select(
        _db.manualPages,
      )..where((p) => p.id.equals(pageId))).getSingle();
      // A marking page (brick 10) stays one: its zone is the whole page.
      final assembly = _db.selectOnly(_db.buildSteps)
        ..addColumns([_db.buildSteps.id])
        ..where(_db.buildSteps.kind.equalsValue(StepKind.assembly));
      await (_db.delete(_db.stepZones)..where(
            (z) => z.pageId.equals(pageId) & z.stepId.isInQuery(assembly),
          ))
          .go();
      // What was read on the old image no longer matches the page.
      await (_db.delete(
        _db.pageReadings,
      )..where((r) => r.pageId.equals(pageId))).go();
      // Colour table rows read there: unchecked ones go, checked ones stay
      // (their swatch is Eric's) but lose their box.
      await (_db.delete(
        _db.colourTableRows,
      )..where((r) => r.pageId.equals(pageId) & r.swatchId.isNull())).go();
      await (_db.update(
        _db.colourTableRows,
      )..where((r) => r.pageId.equals(pageId))).write(
        const ColourTableRowsCompanion(
          pageId: Value(null),
          left: Value(null),
          top: Value(null),
          width: Value(null),
          height: Value(null),
        ),
      );
      await removeEmptySteps(_db, page.kitId);
    });
  }

  /// Saves the notes of a page: the original's, or those of a variant
  /// (brick 9b). Null: no note left.
  Future<void> saveAnnotations(int pageId, String? json, {int? variantId}) {
    if (variantId == null) {
      return (_db.update(_db.manualPages)..where((p) => p.id.equals(pageId)))
          .write(ManualPagesCompanion(annotations: Value(json)));
    }
    if (json == null) {
      return (_db.delete(_db.variantNotes)..where(
            (n) => n.pageId.equals(pageId) & n.variantId.equals(variantId),
          ))
          .go();
    }
    return _db
        .into(_db.variantNotes)
        .insertOnConflictUpdate(
          VariantNote(variantId: variantId, pageId: pageId, annotations: json),
        );
  }

  /// Notes of a variant, by page.
  Stream<Map<int, String>> watchVariantNotes(int variantId) =>
      (_db.select(_db.variantNotes)
            ..where((n) => n.variantId.equals(variantId)))
          .watch()
          .map((rows) => {for (final n in rows) n.pageId: n.annotations});

  /// Whether a variant has notes on the page.
  Future<bool> hasVariantNotes(int pageId) async =>
      (await (_db.select(_db.variantNotes)
                ..where((n) => n.pageId.equals(pageId))
                ..limit(1))
              .get())
          .isNotEmpty;
}

/// Notes of a variant, by page (brick 9b).
final variantNotesProvider = StreamProvider.family<Map<int, String>, int>(
  (ref, variantId) =>
      ref.watch(manualRepositoryProvider).watchVariantNotes(variantId),
);

final manualRepositoryProvider = Provider<ManualRepository>(
  (ref) => ManualRepository(ref.watch(databaseProvider)),
);

/// Pages of one kit's manual, in order.
final manualPagesProvider = StreamProvider.family<List<ManualPage>, int>(
  (ref, kitId) => ref.watch(manualRepositoryProvider).watchPages(kitId),
);
