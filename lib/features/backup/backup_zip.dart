import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';

import 'backup_database.dart';
import 'backup_errors.dart';
import 'backup_manifest.dart';

/// Called after each file; throws [BackupCancelled] when Eric cancelled.
typedef BackupTick = Future<void> Function();

/// Writes the .zip at [path]: the manifest, the compressed database copy,
/// then the images as they are (JPEG files do not shrink). One file at a
/// time, never the whole backup in memory.
Future<void> writeBackupZip({
  required String path,
  required BackupManifest manifest,
  required String databasePath,
  required String imagesRoot,
  required BackupTick onFile,
}) async {
  final zip = ZipFileEncoder()..create(path);
  var complete = false;
  try {
    zip.addArchiveFile(ArchiveFile.string(manifestEntry, manifest.encode()));
    for (final name in manifest.files.keys) {
      if (name == databaseEntry) {
        await zip.addFile(File(databasePath), name);
      } else {
        final relative = name.substring(imagesPrefix.length);
        await zip.addFile(
          File('$imagesRoot/$relative'),
          name,
          ZipFileEncoder.store,
        );
      }
      await onFile();
    }
    complete = true;
  } finally {
    // After a failure, closing may fail too: the first error is the one
    // that matters.
    try {
      await zip.close();
    } catch (_) {
      if (complete) rethrow;
    }
  }
}

/// Reads the whole backup at [path] back and returns its manifest: every
/// listed file present with its size and checksum (CRC), nothing else in
/// the .zip, and a sound database. [scratch] is a file it may overwrite.
/// Throws [BackupDamaged] otherwise.
Future<BackupManifest> checkBackupZip({
  required String path,
  required File scratch,
  required BackupTick onFile,
}) async {
  final input = InputFileStream(path);
  try {
    final archive = ZipDecoder().decodeStream(input, verify: true);
    final entries = {for (final entry in archive) entry.name: entry};
    final manifestBytes = entries.remove(manifestEntry)?.readBytes();
    if (manifestBytes == null) throw const BackupDamaged('no manifest');
    final manifest = BackupManifest.parse(utf8.decode(manifestBytes));
    if (manifest.format != backupFormat) {
      throw BackupDamaged('format ${manifest.format}');
    }
    if (!manifest.files.containsKey(databaseEntry)) {
      throw const BackupDamaged('no database');
    }
    for (final name in entries.keys) {
      if (!manifest.files.containsKey(name)) {
        throw BackupDamaged('$name is not in the manifest');
      }
    }
    for (final MapEntry(key: name, value: size) in manifest.files.entries) {
      final entry = entries[name];
      if (entry == null) throw BackupDamaged('$name is missing');
      // Reading an entry compares its checksum.
      if (name == databaseEntry) {
        final output = OutputFileStream(scratch.path);
        try {
          entry.writeContent(output);
        } finally {
          await output.close();
        }
        if (await scratch.length() != size) {
          throw BackupDamaged('size of $name');
        }
        final (sound, version) = await readDatabaseFile(
          scratch,
          (db) async => (await databaseIsSound(db), await databaseVersion(db)),
        );
        if (!sound) throw const BackupDamaged('integrity_check');
        if (version != manifest.schemaVersion) {
          throw const BackupDamaged('database version');
        }
      } else if (entry.readBytes()?.length != size) {
        throw BackupDamaged('size of $name');
      }
      // Lets go of the image just read.
      entry.clear();
      await onFile();
    }
    return manifest;
  } on FormatException catch (e) {
    // Also what the archive package throws for a cut or altered .zip.
    throw BackupDamaged(e.message);
  } finally {
    await input.close();
    if (scratch.existsSync()) scratch.deleteSync();
  }
}
