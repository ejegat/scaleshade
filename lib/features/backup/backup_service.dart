/// Saves the whole app in one .zip (lot 18a, docs/specs_sauvegarde.md §5).
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import '../../core/app_info.dart';
import '../../core/database/app_database.dart';
import 'backup_database.dart';
import 'backup_errors.dart';
import 'backup_manifest.dart';
import 'backup_zip.dart';

enum BackupStage { writing, checking }

/// "File [done] of [total]" of a [stage].
typedef BackupProgress = ({BackupStage stage, int done, int total});

/// A complete backup, read back after writing.
typedef BackupResult = ({File file, int size, BackupManifest manifest});

/// Lets Eric stop a backup under way.
class BackupCancellation {
  bool _cancelled = false;
  void Function()? _listener;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    _listener?.call();
  }

  void throwIfCancelled() {
    if (_cancelled) throw const BackupCancelled();
  }
}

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
    await _runInIsolate(
      (
        partial: partial,
        manifest: manifest,
        databasePath: copy.path,
        imagesRoot: imagesRoot.path,
        scratch: '${folder.path}/check.sqlite',
        writer: writer,
      ),
      cancel,
      onProgress,
    );
    cancel.throwIfCancelled();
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

/// Writes and checks out of the screen's way, relaying the progress one way
/// and the cancellation the other.
Future<void> _runInIsolate(
  _Job job,
  BackupCancellation cancel,
  void Function(BackupProgress)? onProgress,
) async {
  final messages = ReceivePort();
  SendPort? control;
  final subscription = messages.listen((message) {
    switch (message) {
      case final SendPort port:
        control = port;
        if (cancel.isCancelled) port.send(null);
      case final BackupProgress progress:
        onProgress?.call(progress);
    }
  });
  cancel._listener = () => control?.send(null);
  try {
    await _spawn(job, messages.sendPort);
  } finally {
    cancel._listener = null;
    await subscription.cancel();
    messages.close();
  }
}

/// Apart from [_runInIsolate]: the closure sent to the isolate must only
/// hold what can be sent.
Future<void> _spawn(_Job job, SendPort progress) =>
    Isolate.run(() => _writeAndCheck(job, progress));

Future<void> _writeAndCheck(_Job job, SendPort progress) async {
  final control = ReceivePort();
  var cancelled = false;
  control.listen((_) => cancelled = true);
  progress.send(control.sendPort);

  final total = job.manifest.files.length;
  BackupTick ticker(BackupStage stage) {
    var done = 0;
    return () async {
      // Gives the cancellation a chance to come in.
      await Future<void>.delayed(Duration.zero);
      if (cancelled) throw const BackupCancelled();
      progress.send((stage: stage, done: ++done, total: total));
    };
  }

  try {
    await job.writer(
      path: job.partial,
      manifest: job.manifest,
      databasePath: job.databasePath,
      imagesRoot: job.imagesRoot,
      onFile: ticker(BackupStage.writing),
    );
    await checkBackupZip(
      path: job.partial,
      scratch: File(job.scratch),
      onFile: ticker(BackupStage.checking),
    );
  } finally {
    control.close();
  }
}
