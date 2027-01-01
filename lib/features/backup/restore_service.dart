/// Checks, then prepares a backup to be restored (lot 18b,
/// docs/specs_sauvegarde.md §6). The present data are not touched here:
/// `data_swap.dart` replaces them.
library;

import 'dart:io';

import 'package:drift/native.dart';

import '../../core/database/app_database.dart';
import 'backup_database.dart';
import 'backup_errors.dart';
import 'backup_isolate.dart';
import 'backup_manifest.dart';
import 'backup_zip.dart';
import 'data_swap.dart';

/// Room left free on top of what is extracted.
const _spareBytes = 20 * 1000 * 1000;

/// Reads the whole of [zip] without changing anything. [folder] is emptied
/// and removed.
Future<BackupManifest> inspectBackup({
  required File zip,
  required Directory folder,
  required int schemaVersion,
  BackupCancellation? cancellation,
  void Function(BackupProgress)? onProgress,
  int? freeBytes,
}) async {
  try {
    await _renew(folder);
    final manifest = await runBackupWork(
      _read,
      (
        zip: zip.path,
        folder: folder.path,
        stage: BackupStage.checking,
        withImages: false,
        schemaVersion: schemaVersion,
      ),
      cancel: cancellation ?? BackupCancellation(),
      onProgress: onProgress,
    );
    final needed =
        manifest.files.values.fold(0, (sum, size) => sum + size) + _spareBytes;
    if (freeBytes != null && freeBytes < needed) {
      throw BackupNoSpace(needed - freeBytes);
    }
    return manifest;
  } finally {
    await _remove(folder);
  }
}

/// Extracts [zip] beside the data of [root], in [stagingFolder], and brings
/// its database up to date. What is left there is complete; after an error
/// or a cancellation, nothing is left.
Future<void> stageBackup({
  required File zip,
  required Directory root,
  required int schemaVersion,
  Future<String> Function()? catalogJson,
  BackupCancellation? cancellation,
  void Function(BackupProgress)? onProgress,
}) async {
  final staging = stagingFolder(root);
  final cancel = cancellation ?? BackupCancellation();
  try {
    await _renew(staging);
    await runBackupWork(
      _read,
      (
        zip: zip.path,
        folder: staging.path,
        stage: BackupStage.extracting,
        withImages: true,
        schemaVersion: schemaVersion,
      ),
      cancel: cancel,
      onProgress: onProgress,
    );
    await _upgrade(File('${staging.path}/$databaseEntry'), catalogJson);
    cancel.throwIfCancelled();
  } catch (_) {
    await _remove(staging);
    rethrow;
  }
}

typedef _ReadJob = ({
  String zip,
  String folder,
  BackupStage stage,
  bool withImages,
  int schemaVersion,
});

Future<BackupManifest> _read(
  _ReadJob job,
  BackupTick Function(BackupStage) ticker,
) => readBackupZip(
  path: job.zip,
  database: File('${job.folder}/$databaseEntry'),
  imagesRoot: job.withImages ? Directory(job.folder) : null,
  newestSchema: job.schemaVersion,
  onFile: ticker(job.stage),
);

/// Opens the extracted database as the app would: an older one goes through
/// the usual migrations, here and not on the data in use.
Future<void> _upgrade(File file, Future<String> Function()? catalogJson) async {
  final db = AppDatabase(NativeDatabase.createInBackground(file), catalogJson);
  try {
    // The first query opens the database, hence migrates it.
    await db.customSelect('SELECT COUNT(*) FROM kits').getSingle();
  } finally {
    await db.close();
  }
  final sound = await readDatabaseFile(
    file,
    (read) async =>
        await databaseIsSound(read) &&
        await databaseVersion(read) == db.schemaVersion,
  );
  if (!sound) throw const BackupDamaged('after the migration');
}

Future<void> _renew(Directory folder) async {
  await _remove(folder);
  await folder.create(recursive: true);
}

Future<void> _remove(Directory folder) async {
  if (await folder.exists()) await folder.delete(recursive: true);
}
