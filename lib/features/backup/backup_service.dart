/// Saves the whole app in one .zip (lot 18a, docs/specs_sauvegarde.md §5).
library;

import 'dart:io';

import '../../core/app_info.dart';
import '../../core/database/app_database.dart';
import 'backup_database.dart';
import 'backup_errors.dart';
import 'backup_isolate.dart';
import 'backup_manifest.dart';
import 'backup_zip.dart';

/// A complete backup, read back after writing.
typedef BackupResult = ({File file, int size, BackupManifest manifest});

/// How the .zip is written; the tests replace it to fill the disk.
typedef BackupZipWriter = Future<void> Function({
  required String path,
  required BackupManifest manifest,
  required String databasePath,
  required String imagesRoot,
  required BackupTick onFile,
});

/// Room left free on top of what the backup itself needs.
const _spareBytes = 20 * 1000 * 1000;

/// "scaleshade_sauvegarde_2027-01-01_1252.zip".
String backupFileName(DateTime at) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'scaleshade_sauvegarde_${at.year}-${two(at.month)}-${two(at.day)}'
      '_${two(at.hour)}${two(at.minute)}.zip';
}

/// Writes a backup of [db] and of its images (under [imagesRoot]) into
/// [folder], reads it back, and returns it.
///
/// [folder] belongs to the backups: it is emptied first, which removes the
/// previous backup's file, and after a failure or a cancellation. Without
/// [freeBytes] the free space is not checked beforehand.
Future<BackupResult> createBackup({
  required AppDatabase db,
  required Directory imagesRoot,
  required Directory folder,
  void Function(BackupProgress)? onProgress,
  BackupCancellation? cancellation,
  int? freeBytes,
  DateTime? now,
  BackupZipWriter writer = writeBackupZip,
}) async {
  final createdAt = now ?? DateTime.now();
  final cancel = cancellation ?? BackupCancellation();
  await _empty(folder);
  try {
    await folder.create(recursive: true);
    final copy = File('${folder.path}/$databaseEntry');
    // A clean copy, recent writes included, whatever SQLite still keeps in
    // a journal beside the live file.
    await db.customStatement('VACUUM INTO ?', [copy.path]);
    cancel.throwIfCancelled();

    final manifest = await _describe(copy, imagesRoot, createdAt);
    final databaseSize = manifest.files[databaseEntry]!;
    final total = manifest.files.values.fold(0, (sum, size) => sum + size);
    // The .zip, and the database extracted once more to be checked.
    final needed = total + databaseSize + _spareBytes;
    if (freeBytes != null && freeBytes < needed) {
      throw BackupNoSpace(needed - freeBytes);
    }

    final file = File('${folder.path}/${backupFileName(createdAt)}');
    final partial = '${file.path}.partial';
    await runBackupWork(
      _writeAndCheck,
      (
        partial: partial,
        manifest: manifest,
        databasePath: copy.path,
        imagesRoot: imagesRoot.path,
        scratch: '${folder.path}/check.sqlite',
        writer: writer,
      ),
      cancel: cancel,
      onProgress: onProgress,
    );
    await File(partial).rename(file.path);
    await copy.delete();
    return (file: file, size: await file.length(), manifest: manifest);
  } catch (_) {
    await _empty(folder);
    rethrow;
  }
}

Future<void> _empty(Directory folder) async {
  if (await folder.exists()) await folder.delete(recursive: true);
}

/// Lists what goes in the backup, read from the copy and not from the live
/// database, so that both always agree.
Future<BackupManifest> _describe(
  File copy,
  Directory imagesRoot,
  DateTime createdAt,
) async {
  final (version, counts, images) = await readDatabaseFile(
    copy,
    (db) async => (
      await databaseVersion(db),
      backupCounts((await db.runSelect(countsSql, const [])).single),
      citedImages(await db.runSelect(citedImagesSql, const [])),
    ),
  );
  final files = {databaseEntry: await copy.length()};
  final missing = <MissingImage>[];
  for (final image in images) {
    final file = File('${imagesRoot.path}/${image.path}');
    if (await file.exists()) {
      files['$imagesPrefix${image.path}'] = await file.length();
    } else {
      missing.add(image);
    }
  }
  return BackupManifest(
    appBuild: appBuild,
    schemaVersion: version,
    createdAt: createdAt,
    counts: counts,
    files: files,
    missing: missing,
  );
}

typedef _Job = ({
  String partial,
  BackupManifest manifest,
  String databasePath,
  String imagesRoot,
  String scratch,
  BackupZipWriter writer,
});

Future<void> _writeAndCheck(
  _Job job,
  BackupTick Function(BackupStage) ticker,
) async {
  await job.writer(
    path: job.partial,
    manifest: job.manifest,
    databasePath: job.databasePath,
    imagesRoot: job.imagesRoot,
    onFile: ticker(BackupStage.writing),
  );
  await readBackupZip(
    path: job.partial,
    database: File(job.scratch),
    onFile: ticker(BackupStage.checking),
  );
  await File(job.scratch).delete();
}
