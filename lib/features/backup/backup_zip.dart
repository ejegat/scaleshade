import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';

import 'backup_database.dart';
import 'backup_errors.dart';
import 'backup_isolate.dart';
import 'backup_manifest.dart';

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
      await onFile(manifest.files.length);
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

/// Reads the whole backup at [path] and returns its manifest: every listed
/// file present with its size and checksum (CRC), nothing else in the .zip,
/// no path leading elsewhere, and a sound database.
///
/// The database is extracted to [database], and left there; the images too
/// when [imagesRoot] is given, under their relative paths. Throws
/// [NotABackup], [BackupTooRecent] when its format or its database is newer
/// than this app's ([newestSchema]), or [BackupDamaged].
Future<BackupManifest> readBackupZip({
  required String path,
  required File database,
  required BackupTick onFile,
  Directory? imagesRoot,
  int? newestSchema,
}) async {
  final input = InputFileStream(path);
  try {
    final Map<String, ArchiveFile> entries;
    final BackupManifest manifest;
    try {
      final archive = ZipDecoder().decodeStream(input, verify: true);
      entries = {
        for (final entry in archive)
          if (!entry.isDirectory) entry.name: entry,
      };
      final text = entries.remove(manifestEntry)?.readBytes();
      if (text == null) throw const NotABackup('no manifest');
      manifest = BackupManifest.parse(utf8.decode(text));
    } on FormatException catch (e) {
      // Also what the archive package throws for a cut .zip.
      throw NotABackup(e.message);
    }
    if (manifest.format > backupFormat ||
        newestSchema != null && manifest.schemaVersion > newestSchema) {
      throw const BackupTooRecent();
    }
    if (!manifest.files.containsKey(databaseEntry)) {
      throw const BackupDamaged('no database');
    }
    for (final MapEntry(key: name, value: entry) in entries.entries) {
      if (!manifest.files.containsKey(name)) {
        throw BackupDamaged('$name is not in the manifest');
      }
      if (entry.isSymbolicLink) throw BackupDamaged('$name is a link');
    }
    for (final name in manifest.files.keys) {
      if (!isSafeEntry(name)) throw BackupDamaged('unexpected path $name');
      if (!entries.containsKey(name)) throw BackupDamaged('$name is missing');
    }
    for (final MapEntry(key: name, value: size) in manifest.files.entries) {
      final entry = entries[name]!;
      // Reading an entry compares its checksum.
      if (name == databaseEntry) {
        await _extractDatabase(entry, database, size, manifest.schemaVersion);
      } else {
        final bytes = entry.readBytes();
        if (bytes?.length != size) throw BackupDamaged('size of $name');
        if (imagesRoot != null) {
          final relative = name.substring(imagesPrefix.length);
          File('${imagesRoot.path}/$relative')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(bytes!, flush: true);
        }
      }
      // Lets go of the image just read.
      entry.clear();
      await onFile(manifest.files.length);
    }
    return manifest;
  } on FormatException catch (e) {
    // What the archive package throws for an altered entry.
    throw BackupDamaged(e.message);
  } finally {
    await input.close();
  }
}

Future<void> _extractDatabase(
  ArchiveFile entry,
  File target,
  int size,
  int version,
) async {
  final output = OutputFileStream(target.path);
  try {
    entry.writeContent(output);
  } finally {
    await output.close();
  }
  if (await target.length() != size) throw const BackupDamaged('database size');
  final (bool, int) found;
  try {
    found = await readDatabaseFile(
      target,
      (db) async => (await databaseIsSound(db), await databaseVersion(db)),
    );
  } on Exception catch (e) {
    // SQLite cannot even open it.
    throw BackupDamaged('$e');
  }
  if (found != (true, version)) throw BackupDamaged('database: $found');
}
