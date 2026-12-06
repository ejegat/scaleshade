/// Reads the part numbers of the parts plan page with ML Kit, on the
/// device. Nothing goes through the network.
library;

import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart' show ManualPage;
import '../../core/files/photo_store.dart';
import '../placements/plan_parts.dart';
import 'marker_reader.dart';
import 'parts_plan.dart';
import 'step_reading.dart' show ReadingCancelled;

class PartsPlanReadingService {
  PartsPlanReadingService(this._repo, this._store);

  final PlanPartsRepository _repo;
  final PhotoStore _store;

  /// Reads [page] (the whole page, then its quarters enlarged, so the small
  /// numbers are not missed) and keeps the numbers found, to be checked.
  /// [onProgress] gets the number of images read out of 5.
  Future<List<PlanNumber>> read(
    ManualPage page, {
    required TextReader reader,
    void Function(int done)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final file = _store.fileOf(page.imagePath);
    final bytes = await file.readAsBytes();
    final cut = await Isolate.run(() => planTiles(bytes));
    final words = [...await reader.read(file.path)];
    onProgress?.call(1);
    final temp = await getTemporaryDirectory();
    final tileFile = File('${temp.path}/parts_plan_tile.png');
    try {
      for (final (i, tile) in cut.tiles.indexed) {
        if (isCancelled?.call() ?? false) throw const ReadingCancelled();
        await tileFile.writeAsBytes(tile.png, flush: true);
        words.addAll(wordsOnPage(tile, await reader.read(tileFile.path)));
        onProgress?.call(i + 2);
      }
    } finally {
      if (await tileFile.exists()) await tileFile.delete();
    }
    final numbers = planNumbers(words, width: cut.width, height: cut.height);
    final measured = await Isolate.run(() => measurePlan(bytes, numbers));
    await _repo.saveReading(page.id, measured);
    return measured;
  }
}

final partsPlanReadingServiceProvider = FutureProvider<PartsPlanReadingService>(
  (ref) async => PartsPlanReadingService(
    ref.watch(planPartsRepositoryProvider),
    await ref.watch(photoStoreProvider.future),
  ),
);
