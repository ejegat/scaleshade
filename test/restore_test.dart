import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/backup/backup_database.dart';
import 'package:scaleshade/features/backup/backup_errors.dart';
import 'package:scaleshade/features/backup/backup_isolate.dart';
import 'package:scaleshade/features/backup/backup_manifest.dart';
import 'package:scaleshade/features/backup/backup_service.dart';
import 'package:scaleshade/features/backup/backup_zip.dart';
import 'package:scaleshade/features/backup/data_swap.dart';
import 'package:scaleshade/features/backup/restore_service.dart';

import 'support/schema_undo.dart';

/// The power goes off.
class _Crash implements Exception {}

void _copyFolder(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync()) {
    final target = '${to.path}/${e.uri.pathSegments.lastWhere((s) => s != '')}';
    e is Directory
        ? _copyFolder(e, Directory(target))
        : File(e.path).copySync(target);
  }
}

/// A backup of [root] without opening its database, which would migrate it.
Future<File> _backupUnopened(Directory root, Directory dir) async {
  final database = File('${root.path}/$databaseEntry');
  final version = await readDatabaseFile(database, databaseVersion);
  final path = '${dir.path}/old.zip';
  await writeBackupZip(
    path: path,
    manifest: BackupManifest(
      appBuild: 33,
      schemaVersion: version,
      createdAt: DateTime(2026, 12, 31),
      counts: (kits: 1, pages: 1, pots: 0),
      files: {databaseEntry: database.lengthSync()},
      missing: const [],
    ),
    databasePath: database.path,
    imagesRoot: root.path,
    onFile: (_) async {},
  );
  return File(path);
}

/// Writes [zip] again after [change] on its entries.
File _rezip(
  File zip,
  Map<String, List<int>> Function(Map<String, List<int>>) change, {
  List<String> folders = const [],
}) {
  final files = change({
    for (final f in ZipDecoder().decodeBytes(zip.readAsBytesSync()))
      f.name: f.content,
  });
  final archive = Archive();
  for (final folder in folders) {
    archive.add(ArchiveFile.directory(folder));
  }
  files.forEach((name, bytes) => archive.add(ArchiveFile.bytes(name, bytes)));
  return File('${zip.parent.path}/changed.zip')
    ..writeAsBytesSync(ZipEncoder().encode(archive));
}

Future<void> _extractToFullDisk(
  ({String zip, String folder}) job,
  BackupTick Function(BackupStage) ticker,
) async {
  Directory(job.folder).createSync();
  final database = File('${job.folder}/$databaseEntry');
  Link(database.path).createSync('/dev/full');
  await readBackupZip(
    path: job.zip,
    database: database,
    onFile: ticker(BackupStage.extracting),
  );
}

/// A swap step that crashes at the [at]th change on the disk.
SwapStep _crashAt(int at) {
  var step = 0;
  return (_) {
    if (step++ == at) throw _Crash();
  };
}

void main() {
  // Several databases in one test, each on its own file.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  final now = DateTime(2027, 1, 1, 14, 10);

  setUp(() => dir = Directory.systemTemp.createTempSync('scaleshade_restore'));
  tearDown(() => dir.deleteSync(recursive: true));

  Uint8List bytesOf(int seed) => Uint8List.fromList([
    for (var i = 0; i < 3000; i++) (i * i * 31 + seed * 97 + i) & 0xFF,
  ]);

  AppDatabase open(Directory root) {
    root.createSync(recursive: true);
    return AppDatabase(NativeDatabase(File('${root.path}/scaleshade.sqlite')));
  }

  /// A kit with its photo, pages, notes, variant and decals.
  Future<void> fill(Directory root, {String name = 'Spitfire'}) async {
    final db = open(root);
    final kit = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: name,
            manufacturer: 'Tamiya',
            reference: '61119',
            scale: '1/48',
            photoPath: const Value('kit_photos/box.jpg'),
          ),
        );
    final page = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kit,
            pageNumber: 1,
            imagePath: 'manual_pages/kit_$kit/p1.jpg',
            annotations: const Value('{"strokes":[]}'),
          ),
        );
    final step = await db
        .into(db.buildSteps)
        .insert(
          BuildStepsCompanion.insert(
            kitId: kit,
            number: 1,
            isDone: const Value(true),
          ),
        );
    final variant = await db
        .into(db.schemeVariants)
        .insert(
          SchemeVariantsCompanion.insert(
            kitId: kit,
            name: 'Malte',
            sortOrder: 0,
          ),
        );
    await db
        .into(db.variantNotes)
        .insert(
          VariantNotesCompanion.insert(
            variantId: variant,
            pageId: page,
            annotations: '{"strokes":[1]}',
          ),
        );
    final sheet = await db
        .into(db.decalSheets)
        .insert(
          DecalSheetsCompanion.insert(
            origin: DecalSheetOrigin.values.first,
            kitId: Value(kit),
          ),
        );
    final decal = await db
        .into(db.decals)
        .insert(DecalsCompanion.insert(sheetId: sheet, number: '14a'));
    await db
        .into(db.decalPlacements)
        .insert(
          DecalPlacementsCompanion.insert(
            kitId: kit,
            stepId: step,
            pageId: page,
            decalId: decal,
            left: 0.1,
            top: 0.2,
            width: 0.3,
            height: 0.4,
          ),
        );
    await db
        .into(db.keptPaintsBefore)
        .insert(KeptPaintsBeforeCompanion.insert(stepId: step));
    await db.close();
    for (final (i, path) in [
      'kit_photos/box.jpg',
      'manual_pages/kit_$kit/p1.jpg',
    ].indexed) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytesOf(name.hashCode + i));
    }
  }

  /// Every row of every table, and every image: what a state is.
  Future<Map<String, Object>> stateOf(Directory root) async {
    final state = <String, Object>{};
    final db = open(root);
    for (final table in db.allTables) {
      final rows = await db
          .customSelect('SELECT * FROM ${table.actualTableName}')
          .get();
      state[table.actualTableName] = [for (final row in rows) '${row.data}'];
    }
    await db.close();
    for (final folder in imageFolders) {
      final images = Directory('${root.path}/$folder');
      if (!images.existsSync()) continue;
      for (final file in images.listSync(recursive: true).whereType<File>()) {
        state[file.path.substring(root.path.length)] = file.readAsBytesSync();
      }
    }
    return state;
  }

  Future<File> backupOf(Directory root) async {
    final db = open(root);
    final result = await createBackup(
      db: db,
      imagesRoot: root,
      folder: Directory('${dir.path}/backup'),
      now: now,
    );
    await db.close();
    return result.file.copy('${dir.path}/saved.zip');
  }

  Future<BackupManifest> inspect(File zip, {int? freeBytes}) => inspectBackup(
    zip: zip,
    folder: Directory('${dir.path}/check'),
    schemaVersion: 40,
    freeBytes: freeBytes,
  );

  Future<void> stage(File zip, Directory root) =>
      stageBackup(zip: zip, root: root, schemaVersion: 40);

  /// Nothing of a swap is left in [root], apart from the state of before.
  void expectTidy(Directory root, {required bool before}) {
    final names = [
      for (final e in root.listSync())
        e.uri.pathSegments.lastWhere((s) => s != ''),
    ];
    expect(names, isNot(contains('restore_staging')));
    expect(names, isNot(contains('discarded')));
    expect(names, isNot(contains('restore_journal.json')));
    expect(names.contains('before_restore'), before);
  }

  test('round trip into an empty app: same rows in every table, same '
      'images', () async {
    final from = Directory('${dir.path}/from');
    final to = Directory('${dir.path}/to');
    await fill(from);
    final zip = await backupOf(from);
    final empty = open(to);
    await empty.customSelect('SELECT 1').get();
    await empty.close();

    final manifest = await inspect(zip);
    expect(manifest.counts, (kits: 1, pages: 1, pots: 0));
    await stage(zip, to);
    swapInRestored(to, now: now);

    expect(await stateOf(to), await stateOf(from));
    expect(restoredAt(to), now);
    expectTidy(to, before: true);
  });

  test('coming back gives the exact state of before, once', () async {
    final from = Directory('${dir.path}/from');
    final to = Directory('${dir.path}/to');
    await fill(from);
    await fill(to, name: 'Shelby');
    final before = await stateOf(to);
    await stage(await backupOf(from), to);
    swapInRestored(to, now: now);
    expect(await stateOf(to), isNot(before));

    swapBackBefore(to);

    expect(await stateOf(to), before);
    expect(restoredAt(to), isNull);
    expectTidy(to, before: false);
  });

  test('keeping the restored data frees the space', () async {
    final from = Directory('${dir.path}/from');
    final to = Directory('${dir.path}/to');
    await fill(from);
    await fill(to, name: 'Shelby');
    await stage(await backupOf(from), to);
    swapInRestored(to, now: now);
    forgetBefore(to);
    expect(await stateOf(to), await stateOf(from));
    expect(restoredAt(to), isNull);
    expectTidy(to, before: false);
  });

  group('power cut', () {
    /// Runs [swap] with a cut at each step in turn, then recovers, itself
    /// cut at each step in turn: always [before] or [after], never a mix.
    Future<void> cutEverywhere({
      required Directory template,
      required Map<String, Object> before,
      required Map<String, Object> after,
      required void Function(Directory root, SwapStep step) swap,
    }) async {
      var sawBefore = 0;
      var sawAfter = 0;
      for (var at = 0; ; at++) {
        var finished = true;
        for (var again = 0; ; again++) {
          final root = Directory('${dir.path}/cut_${at}_$again');
          _copyFolder(template, root);
          try {
            swap(root, _crashAt(at));
          } on _Crash {
            finished = false;
          }
          var recovered = true;
          try {
            recoverData(root, onStep: _crashAt(again));
          } on _Crash {
            recovered = false;
            recoverData(root);
          }
          final state = await stateOf(root);
          final reason = 'cut at step $at, then $again';
          expect(state, anyOf(equals(before), equals(after)), reason: reason);
          expect(
            File('${root.path}/restore_journal.json').existsSync(),
            isFalse,
            reason: reason,
          );
          expectTidy(root, before: restoredAt(root) != null);
          '$state' == '$before' ? sawBefore++ : sawAfter++;
          root.deleteSync(recursive: true);
          if (recovered) break;
        }
        if (finished) break;
      }
      expect(sawBefore, greaterThan(5));
      expect(sawAfter, greaterThan(0));
    }

    for (final photos in [true, false]) {
      test(
        'while restoring, ${photos ? 'with' : 'without'} images before',
        () async {
          final from = Directory('${dir.path}/from');
          final to = Directory('${dir.path}/to');
          await fill(from);
          await fill(to, name: 'Shelby');
          if (!photos) {
            Directory('${to.path}/kit_photos').deleteSync(recursive: true);
          }
          final before = await stateOf(to);
          await stage(await backupOf(from), to);
          await cutEverywhere(
            template: to,
            before: before,
            after: await stateOf(from),
            swap: (root, step) => swapInRestored(root, now: now, onStep: step),
          );
        },
      );
    }

    test('while coming back: the state of before is never lost', () async {
      final from = Directory('${dir.path}/from');
      final to = Directory('${dir.path}/to');
      await fill(from);
      await fill(to, name: 'Shelby');
      final shelby = await stateOf(to);
      await stage(await backupOf(from), to);
      swapInRestored(to, now: now);
      await cutEverywhere(
        template: to,
        before: await stateOf(to),
        after: shelby,
        swap: (root, step) {
          try {
            swapBackBefore(root, onStep: step);
          } finally {
            // Either the data, or still there to come back to.
            final live = File('${root.path}/scaleshade.sqlite');
            final kept = File('${root.path}/before_restore/scaleshade.sqlite');
            expect(live.existsSync() || kept.existsSync(), isTrue);
          }
        },
      );
    });
  });

  test('an older backup goes through the migrations', () async {
    final from = Directory('${dir.path}/from');
    final to = Directory('${dir.path}/to')..createSync();
    await fill(from);
    final db = open(from);
    await undoVersion40(db);
    await db.customStatement('PRAGMA user_version = 39');
    await db.close();
    // Saved as it is, without reopening it in this version.
    final zip = await _backupUnopened(from, dir);

    final manifest = await inspect(zip);
    expect(manifest.schemaVersion, 39);
    await stage(zip, to);
    swapInRestored(to, now: now);
    final state = await stateOf(to);
    expect(state['kits'], hasLength(1));
    expect(state['kept_paints_before'], isEmpty);
  });

  group('refused, data untouched:', () {
    Future<void> expectRefused(
      File zip,
      TypeMatcher<Object> error,
      String message,
    ) async {
      final to = Directory('${dir.path}/to');
      await fill(to, name: 'Shelby');
      final before = await stateOf(to);
      for (final work in [() => inspect(zip), () => stage(zip, to)]) {
        Object? caught;
        try {
          await work();
        } catch (e) {
          caught = e;
        }
        expect(caught, error);
        expect(restoreErrorText(caught!), message);
      }
      expect(await stateOf(to), before);
      expectTidy(to, before: false);
      expect(Directory('${dir.path}/check').existsSync(), isFalse);
    }

    Future<File> changed(
      Map<String, List<int>> Function(Map<String, List<int>>) change,
    ) async {
      final from = Directory('${dir.path}/from');
      await fill(from);
      return _rezip(await backupOf(from), change);
    }

    /// Changes the manifest's text too.
    List<int> edited(List<int> manifest, String from, String to) {
      final text = String.fromCharCodes(manifest);
      expect(text, contains(from));
      return text.replaceAll(from, to).codeUnits;
    }

    const notOurs =
        'Ce fichier n’est pas une sauvegarde ScaleShade, ou il est incomplet.';
    const damaged = 'Sauvegarde abîmée : rien n’a été changé.';
    const tooRecent =
        'Sauvegarde faite avec une version plus récente : mettez d’abord '
        'l’appli à jour.';

    test('another .zip', () async {
      final zip = await changed((files) => files..remove('manifest.json'));
      await expectRefused(zip, isA<NotABackup>(), notOurs);
    });

    test('a file that is no .zip', () async {
      final file = File('${dir.path}/photo.zip')..writeAsBytesSync(bytesOf(3));
      await expectRefused(file, isA<NotABackup>(), notOurs);
    });

    test('a truncated file', () async {
      final zip = await changed((files) => files);
      final bytes = zip.readAsBytesSync();
      zip.writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 2));
      await expectRefused(zip, isA<NotABackup>(), notOurs);
    });

    test('a newer database', () async {
      final newer = await changed(
        (files) => files
          ..['manifest.json'] = edited(
            files['manifest.json']!,
            '"schemaVersion": 40',
            '"schemaVersion": 41',
          ),
      );
      await expectRefused(newer, isA<BackupTooRecent>(), tooRecent);
    });

    test('a newer format', () async {
      final newer = await changed(
        (files) => files
          ..['manifest.json'] = edited(
            files['manifest.json']!,
            '"format": 1',
            '"format": 2',
          ),
      );
      await expectRefused(newer, isA<BackupTooRecent>(), tooRecent);
    });

    test('a missing image', () async {
      final zip = await changed(
        (files) => files..remove('files/kit_photos/box.jpg'),
      );
      await expectRefused(zip, isA<BackupDamaged>(), damaged);
    });

    test('a database that is none', () async {
      final zip = await changed((files) {
        final size = files[databaseEntry]!.length;
        return files..[databaseEntry] = List.filled(size, 7);
      });
      await expectRefused(zip, isA<BackupDamaged>(), damaged);
    });

    for (final path in [
      'files/../scaleshade.sqlite',
      'files/kit_photos/../../outside.jpg',
      'files/flutter_assets/box.jpg',
      '/files/kit_photos/box.jpg',
    ]) {
      test('a path leading elsewhere: $path', () async {
        final zip = await changed((files) {
          const old = 'files/kit_photos/box.jpg';
          files['manifest.json'] = edited(files['manifest.json']!, old, path);
          return files..[path] = files.remove(old)!;
        });
        await expectRefused(zip, isA<BackupDamaged>(), damaged);
        expect(File('${dir.path}/outside.jpg').existsSync(), isFalse);
      });
    }
  });

  test('a backup opened and zipped again on a PC is still good', () async {
    final from = Directory('${dir.path}/from');
    await fill(from);
    final zip = _rezip(
      await backupOf(from),
      (files) => files,
      folders: ['files/', 'files/kit_photos/'],
    );
    expect((await inspect(zip)).counts.kits, 1);
  });

  test('not enough space is said before anything is extracted', () async {
    final from = Directory('${dir.path}/from');
    await fill(from);
    final zip = await backupOf(from);
    await expectLater(
      inspect(zip, freeBytes: 1000),
      throwsA(
        isA<BackupNoSpace>().having(
          restoreErrorText,
          'text',
          startsWith('Il manque environ 2'),
        ),
      ),
    );
  });

  test('a disk that fills up while extracting leaves nothing', () async {
    final from = Directory('${dir.path}/from');
    await fill(from);
    final zip = await backupOf(from);
    Object? error;
    try {
      await runBackupWork(_extractToFullDisk, (
        zip: zip.path,
        folder: '${dir.path}/full',
      ), cancel: BackupCancellation());
    } catch (e) {
      error = e;
    }
    expect(isDiskFull(error!), isTrue, reason: '$error');
    expect(
      restoreErrorText(error),
      'La tablette est pleine : rien n’a été changé.',
    );
  }, skip: File('/dev/full').existsSync() ? false : 'needs /dev/full (Linux)');

  test('cancelling the extraction leaves nothing', () async {
    final from = Directory('${dir.path}/from');
    final to = Directory('${dir.path}/to');
    await fill(from);
    await fill(to, name: 'Shelby');
    final before = await stateOf(to);
    final zip = await backupOf(from);
    final cancellation = BackupCancellation();
    await expectLater(
      stageBackup(
        zip: zip,
        root: to,
        schemaVersion: 40,
        cancellation: cancellation,
        onProgress: (_) => cancellation.cancel(),
      ),
      throwsA(isA<BackupCancelled>()),
    );
    expect(await stateOf(to), before);
    expectTidy(to, before: false);
  });
}
