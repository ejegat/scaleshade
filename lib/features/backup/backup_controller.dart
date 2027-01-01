import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/database/table_watch.dart';
import '../../core/files/photo_store.dart';
import 'backup_database.dart';
import 'backup_device.dart';
import 'backup_errors.dart';
import 'backup_isolate.dart';
import 'backup_log.dart';
import 'backup_manifest.dart';
import 'backup_service.dart';

final backupDeviceProvider = Provider<BackupDevice>(
  (ref) => const BackupDevice(),
);

/// The part of [createBackup] the controller uses.
typedef BackupRunner = Future<BackupResult> Function({
  required AppDatabase db,
  required Directory imagesRoot,
  required Directory folder,
  void Function(BackupProgress)? onProgress,
  BackupCancellation? cancellation,
  int? freeBytes,
});

/// Replaced in the widget tests, where files and isolates never answer.
final backupRunnerProvider = Provider<BackupRunner>((ref) => createBackup);

/// Where backups are written, kept until the next one.
final backupFolderProvider = FutureProvider<Directory>(
  (ref) async => Directory('${(await getTemporaryDirectory()).path}/backup'),
);

final backupLogProvider = FutureProvider<BackupLog>(
  (ref) async => BackupLog((await ref.watch(photoStoreProvider.future)).root),
);

/// The last backup saved or shared; null when there is none.
final lastBackupProvider = FutureProvider<LastBackup?>(
  (ref) async => (await ref.watch(backupLogProvider.future)).read(),
);

/// What a backup made now would hold.
typedef BackupContent = ({BackupCounts counts, int bytes});

final backupContentProvider = StreamProvider<BackupContent>((ref) async* {
  final db = ref.watch(databaseProvider);
  final store = await ref.watch(photoStoreProvider.future);
  yield* db.watchTables({db.kits, db.manualPages, db.stockItems}, () async {
    final counts = await db.customSelect(countsSql).getSingle();
    final images = await db.customSelect(citedImagesSql).get();
    final size = await db
        .customSelect(
          'SELECT page_count * page_size AS size '
          'FROM pragma_page_count(), pragma_page_size()',
        )
        .getSingle();
    var bytes = size.read<int>('size');
    for (final image in citedImages(images.map((row) => row.data))) {
      final stat = await store.fileOf(image.path).stat();
      if (stat.type != FileSystemEntityType.notFound) bytes += stat.size;
    }
    return (counts: backupCounts(counts.data), bytes: bytes);
  });
});

sealed class BackupState {
  const BackupState();
}

/// Nothing under way.
class BackupIdle extends BackupState {
  const BackupIdle();
}

class BackupRunning extends BackupState {
  const BackupRunning([this.progress]);

  /// Null while the database is being copied.
  final BackupProgress? progress;
}

/// A complete file waits to be saved or shared.
class BackupReady extends BackupState {
  const BackupReady(this.result);

  final BackupResult result;
}

class BackupFailed extends BackupState {
  const BackupFailed(this.message);

  final String message;
}

final backupControllerProvider =
    NotifierProvider<BackupController, BackupState>(BackupController.new);

class BackupController extends Notifier<BackupState> {
  BackupCancellation? _cancellation;

  @override
  BackupState build() => const BackupIdle();

  Future<void> start() async {
    if (state is BackupRunning) return;
    final cancellation = _cancellation = BackupCancellation();
    state = const BackupRunning();
    try {
      final store = await ref.read(photoStoreProvider.future);
      final folder = await ref.read(backupFolderProvider.future);
      final result = await ref.read(backupRunnerProvider)(
        db: ref.read(databaseProvider),
        imagesRoot: store.root,
        folder: folder,
        freeBytes: await ref.read(backupDeviceProvider).freeBytes(),
        cancellation: cancellation,
        onProgress: (progress) => state = BackupRunning(progress),
      );
      state = BackupReady(result);
    } on BackupCancelled {
      state = const BackupIdle();
    } catch (e) {
      state = BackupFailed(backupErrorText(e));
    } finally {
      _cancellation = null;
    }
  }

  void cancel() => _cancellation?.cancel();

  /// « Enregistrer sur la tablette » or « Partager ». Returns what to tell
  /// Eric, null when he gave up.
  Future<String?> deliver(BackupDelivery delivery) async {
    final ready = state;
    if (ready is! BackupReady) return null;
    final file = ready.result.file;
    // Android may clear the app's temporary files at any time.
    if (!file.existsSync()) {
      state = const BackupFailed(
        'Android a effacé le fichier temporaire. Recommencez la sauvegarde.',
      );
      return null;
    }
    final device = ref.read(backupDeviceProvider);
    try {
      final done = switch (delivery) {
        BackupDelivery.saved => await device.save(file),
        BackupDelivery.shared => await device.share(file),
      };
      if (!done) return null;
    } catch (e) {
      return isDiskFull(e)
          ? 'Pas assez de place à cet endroit : le fichier n’a pas été '
                'enregistré.'
          : switch (delivery) {
              BackupDelivery.saved => 'L’enregistrement a échoué : $e',
              BackupDelivery.shared => 'Le partage a échoué : $e',
            };
    }
    // The day the file left the app, not the day it was made (spec §7).
    final log = await ref.read(backupLogProvider.future);
    try {
      await log.write((at: DateTime.now(), delivery: delivery));
    } on FileSystemException {
      // The backup itself is safe: only its date is lost.
    }
    ref.invalidate(lastBackupProvider);
    return switch (delivery) {
      BackupDelivery.saved => 'Sauvegarde enregistrée.',
      BackupDelivery.shared => 'Sauvegarde partagée.',
    };
  }
}
