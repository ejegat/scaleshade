import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/catalog_import.dart';
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import 'backup_controller.dart';
import 'backup_errors.dart';
import 'backup_isolate.dart';
import 'backup_manifest.dart';
import 'data_host.dart';
import 'data_swap.dart';
import 'restore_service.dart';

/// A backup that was read and found good.
typedef RestoreCandidate = ({File file, BackupManifest manifest});

sealed class RestoreState {
  const RestoreState();
}

class RestoreIdle extends RestoreState {
  const RestoreIdle();
}

/// Reading or extracting the file; the present data are untouched.
class RestoreWorking extends RestoreState {
  const RestoreWorking([this.progress]);

  final BackupProgress? progress;
}

class RestoreFailed extends RestoreState {
  const RestoreFailed(this.message);

  final String message;
}

/// When the present data were restored, while « Revenir aux données d’avant »
/// is possible; null otherwise.
final restoredAtProvider = FutureProvider<DateTime?>(
  (ref) async => restoredAt((await ref.watch(photoStoreProvider.future)).root),
);

final restoreControllerProvider =
    NotifierProvider<RestoreController, RestoreState>(RestoreController.new);

class RestoreController extends Notifier<RestoreState> {
  BackupCancellation? _cancellation;

  @override
  RestoreState build() => const RestoreIdle();

  /// Android's file picker. Null when Eric gave up.
  Future<File?> pick() async {
    state = const RestoreIdle();
    try {
      return await ref.read(backupDeviceProvider).pick();
    } catch (e) {
      state = RestoreFailed(restoreErrorText(e));
      return null;
    }
  }

  /// Reads the whole of [file]. Null when it is refused or cancelled: the
  /// state says why, and the copy made by the picker is deleted.
  Future<RestoreCandidate?> inspect(File file) async {
    final manifest = await _work(
      (cancellation, onProgress) async => inspectBackup(
        zip: file,
        folder: Directory(
          '${(await ref.read(backupFolderProvider.future)).path}_check',
        ),
        schemaVersion: ref.read(databaseProvider).schemaVersion,
        freeBytes: await ref.read(backupDeviceProvider).freeBytes(),
        cancellation: cancellation,
        onProgress: onProgress,
      ),
    );
    if (manifest == null) {
      await discard(file);
      return null;
    }
    return (file: file, manifest: manifest);
  }

  /// Extracts [candidate] beside the present data. False when it failed or
  /// was cancelled.
  Future<bool> prepare(RestoreCandidate candidate) async {
    final done = await _work((cancellation, onProgress) async {
      await stageBackup(
        zip: candidate.file,
        root: (await ref.read(photoStoreProvider.future)).root,
        schemaVersion: ref.read(databaseProvider).schemaVersion,
        catalogJson: loadBundledCatalog,
        cancellation: cancellation,
        onProgress: onProgress,
      );
      return true;
    });
    await discard(candidate.file);
    return done ?? false;
  }

  /// Puts what [prepare] extracted in place. This controller does not
  /// outlive it.
  Future<void> replace() => ref
      .read(dataReplacerProvider)
      .replace(
        db: ref.read(databaseProvider),
        swap: (root) => swapInRestored(root, now: DateTime.now()),
        done:
            'Données restaurées. Vérifiez vos maquettes : les données d’avant '
            'sont gardées, et l’écran Sauvegarde permet d’y revenir.',
      );

  /// « Revenir aux données d’avant ».
  Future<void> undo() => ref
      .read(dataReplacerProvider)
      .replace(
        db: ref.read(databaseProvider),
        swap: swapBackBefore,
        done: 'Vos données d’avant la restauration sont revenues.',
      );

  /// « Tout est bon, libérer la place ».
  Future<void> keep() async {
    try {
      forgetBefore((await ref.read(photoStoreProvider.future)).root);
    } catch (e) {
      state = RestoreFailed('La place n’a pas pu être libérée : $e');
    }
    ref.invalidate(restoredAtProvider);
  }

  void cancel() => _cancellation?.cancel();

  /// Deletes the copy the picker made of the chosen file, which stays where
  /// it was.
  Future<void> discard(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Android clears its temporary files in the end.
    }
  }

  Future<T?> _work<T>(
    Future<T> Function(BackupCancellation, void Function(BackupProgress)) work,
  ) async {
    final cancellation = _cancellation = BackupCancellation();
    state = const RestoreWorking();
    try {
      final result = await work(
        cancellation,
        (progress) => state = RestoreWorking(progress),
      );
      state = const RestoreIdle();
      return result;
    } on BackupCancelled {
      state = const RestoreIdle();
      return null;
    } catch (e) {
      state = RestoreFailed(restoreErrorText(e));
      return null;
    } finally {
      _cancellation = null;
    }
  }
}
