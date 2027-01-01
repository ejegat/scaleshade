import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/app_info.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/backup/backup_database.dart';
import 'package:scaleshade/features/backup/backup_errors.dart';
import 'package:scaleshade/features/backup/backup_isolate.dart';
import 'package:scaleshade/features/backup/backup_log.dart';
import 'package:scaleshade/features/backup/backup_manifest.dart';
import 'package:scaleshade/features/backup/backup_service.dart';
import 'package:scaleshade/features/backup/backup_zip.dart';

/// Sends the .zip to a disk that is always full.
Future<void> _writeToFullDisk({
  required String path,
  required BackupManifest manifest,
  required String databasePath,
  required String imagesRoot,
  required BackupTick onFile,
}) {
  Link(path).createSync('/dev/full');
  return writeBackupZip(
    path: path,
    manifest: manifest,
    databasePath: databasePath,
    imagesRoot: imagesRoot,
    onFile: onFile,
  );
}

/// Cuts the end of the .zip, as a write that stopped half-way would.
Future<void> _writeTruncated({
  required String path,
  required BackupManifest manifest,
  required String databasePath,
  required String imagesRoot,
  required BackupTick onFile,
}) async {
  await writeBackupZip(
    path: path,
    manifest: manifest,
    databasePath: databasePath,
    imagesRoot: imagesRoot,
    onFile: onFile,
  );
  final file = File(path);
  final bytes = file.readAsBytesSync();
  file.writeAsBytesSync(bytes.sublist(0, bytes.length * 2 ~/ 3));
}

void main() {
  late Directory dir;
  late Directory images;
  late Directory folder;
  late AppDatabase db;
  final now = DateTime(2027, 1, 1, 12, 52);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('scaleshade_backup');
    images = Directory('${dir.path}/store');
    folder = Directory('${dir.path}/backup');
    // WAL: recent writes stay beside the database file.
    db = AppDatabase(
      NativeDatabase(
        File('${dir.path}/live.sqlite'),
        setup: (raw) => raw.execute('PRAGMA journal_mode = WAL'),
      ),
    );
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// Bytes that do not compress, different for each [seed].
  Uint8List bytesOf(int seed) => Uint8List.fromList([
    for (var i = 0; i < 5000; i++) (i * i * 31 + seed * 97 + i) & 0xFF,
  ]);

  void addImage(String path, int seed) => File('${images.path}/$path')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytesOf(seed));

  /// A kit with a box photo and two pages, notes on the first one.
  Future<void> fill() async {
    final kit = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'Spitfire',
            manufacturer: 'Tamiya',
            reference: '61119',
            scale: '1/48',
            photoPath: const Value('kit_photos/box.jpg'),
          ),
        );
    addImage('kit_photos/box.jpg', 0);
    for (final number in [1, 2]) {
      final path = 'manual_pages/kit_$kit/p$number.jpg';
      await db
          .into(db.manualPages)
          .insert(
            ManualPagesCompanion.insert(
              kitId: kit,
              pageNumber: number,
              imagePath: path,
              annotations: Value(number == 1 ? '{"strokes":[]}' : null),
            ),
          );
      addImage(path, number);
    }
    await db
        .into(db.stockItems)
        .insert(
          StockItemsCompanion.insert(
            label: const Value('Vernis'),
            closedCount: const Value(2),
            openedCount: const Value(1),
          ),
        );
  }

  Future<BackupResult> backup({
    BackupZipWriter writer = writeBackupZip,
    BackupCancellation? cancellation,
    void Function(BackupProgress)? onProgress,
    int? freeBytes,
  }) => createBackup(
    db: db,
    imagesRoot: images,
    folder: folder,
    now: now,
    writer: writer,
    cancellation: cancellation,
    onProgress: onProgress,
    freeBytes: freeBytes,
  );

  Archive unzip(File file) =>
      ZipDecoder().decodeBytes(file.readAsBytesSync(), verify: true);

  test('the .zip holds the manifest, the database and the cited images, '
      'byte for byte', () async {
    await fill();
    addImage('manual_pages/kit_1/orphan.jpg', 9);
    final progress = <BackupProgress>[];

    final result = await backup(onProgress: progress.add);

    expect(
      result.file.path,
      '${folder.path}/scaleshade_sauvegarde_2027-01-01_1252.zip',
    );
    expect(result.size, result.file.lengthSync());
    // Nothing else is left behind.
    expect(folder.listSync(), hasLength(1));

    final zip = unzip(result.file);
    expect(zip.map((f) => f.name), [
      'manifest.json',
      'scaleshade.sqlite',
      'files/kit_photos/box.jpg',
      'files/manual_pages/kit_1/p1.jpg',
      'files/manual_pages/kit_1/p2.jpg',
    ]);
    expect(zip.find('files/kit_photos/box.jpg')!.content, bytesOf(0));
    expect(zip.find('files/manual_pages/kit_1/p2.jpg')!.content, bytesOf(2));

    final json = jsonDecode(
      utf8.decode(zip.find('manifest.json')!.content),
    ) as Map<String, Object?>;
    expect(json['format'], 1);
    expect(json['appBuild'], appBuild);
    expect(json['schemaVersion'], db.schemaVersion);
    expect(json['createdAt'], '2027-01-01T12:52:00.000');
    expect(json['counts'], {'kits': 1, 'pages': 2, 'pots': 3});
    expect(json['missing'], isEmpty);
    expect(json['files'], hasLength(4));
    expect(
      json['files'],
      contains(equals({'path': 'files/kit_photos/box.jpg', 'size': 5000})),
    );

    // Written, then checked, file by file.
    expect(progress, hasLength(8));
    expect(progress.first, (stage: BackupStage.writing, done: 1, total: 4));
    expect(progress.last, (stage: BackupStage.checking, done: 4, total: 4));
  });

  test('the database copy keeps its version, every row and the writes just '
      'made', () async {
    await fill();
    await db.customStatement("UPDATE kits SET name = 'Spitfire Mk.I'");

    final result = await backup();

    final copy = File('${dir.path}/copy.sqlite')
      ..writeAsBytesSync(unzip(result.file).find('scaleshade.sqlite')!.content);
    await readDatabaseFile(copy, (read) async {
      expect(await databaseVersion(read), db.schemaVersion);
      final names = await read.runSelect('SELECT name FROM kits', const []);
      expect(names.single['name'], 'Spitfire Mk.I');
      for (final table in db.allTables) {
        final sql = 'SELECT * FROM ${table.actualTableName}';
        final live = await db.customSelect(sql).get();
        expect(await read.runSelect(sql, const []), [
          for (final row in live) row.data,
        ], reason: table.actualTableName);
      }
    });
  });

  test('a missing image is reported with its kit, the rest is saved', () async {
    await fill();
    File('${images.path}/manual_pages/kit_1/p1.jpg').deleteSync();

    final result = await backup();

    expect(result.manifest.missing, [
      (path: 'manual_pages/kit_1/p1.jpg', kit: 'Spitfire'),
    ]);
    expect(unzip(result.file), hasLength(4));
  });

  test('a new backup replaces the file of the previous one', () async {
    await fill();
    final first = await backup();
    final second = await createBackup(
      db: db,
      imagesRoot: images,
      folder: folder,
      now: now.add(const Duration(minutes: 5)),
    );
    expect(first.file.existsSync(), isFalse);
    expect(folder.listSync().single.path, second.file.path);
  });

  test('a truncated file is never given as a backup', () async {
    await fill();
    await expectLater(
      backup(writer: _writeTruncated),
      throwsA(isA<BackupDamaged>()),
    );
    expect(folder.existsSync(), isFalse);
  });

  group('reading back refuses', () {
    Future<void> expectDamaged(File file) => expectLater(
      readBackupZip(
        path: file.path,
        database: File('${dir.path}/scratch.sqlite'),
        onFile: (_) async {},
      ),
      throwsA(isA<BackupDamaged>()),
    );

    Future<File> rebuilt(void Function(Archive) change) async {
      await fill();
      final archive = unzip((await backup()).file);
      final copy = Archive();
      for (final f in archive) {
        copy.add(ArchiveFile.bytes(f.name, f.content));
      }
      change(copy);
      return File('${dir.path}/changed.zip')
        ..writeAsBytesSync(ZipEncoder().encode(copy));
    }

    test('a file cut anywhere', () async {
      await fill();
      final bytes = (await backup()).file.readAsBytesSync();
      final cut = File('${dir.path}/cut.zip');
      for (final length in [0, 10, bytes.length ~/ 2, bytes.length - 30]) {
        cut.writeAsBytesSync(bytes.sublist(0, length));
        await expectDamaged(cut);
      }
    });

    test('an image altered without changing its size', () async {
      await fill();
      final file = (await backup()).file;
      final bytes = file.readAsBytesSync();
      // Images are stored as they are: the last one is near the end.
      final needle = bytesOf(2).sublist(0, 64);
      final at = Iterable<int>.generate(bytes.length - 64).firstWhere(
        (i) =>
            Iterable<int>.generate(64).every((j) => bytes[i + j] == needle[j]),
      );
      bytes[at + 100] ^= 0xFF;
      file.writeAsBytesSync(bytes);
      await expectDamaged(file);
    });

    test('a missing image', () async {
      await expectDamaged(
        await rebuilt((zip) {
          zip.removeFile(zip.find('files/kit_photos/box.jpg')!);
        }),
      );
    });

    test('a file without manifest', () async {
      await expectDamaged(
        await rebuilt((zip) => zip.removeFile(zip.find('manifest.json')!)),
      );
    });
  });

  test('a full disk: clear message, no file left', () async {
    await fill();
    Object? error;
    try {
      await backup(writer: _writeToFullDisk);
    } catch (e) {
      error = e;
    }
    expect(error, isNotNull);
    expect(isDiskFull(error!), isTrue, reason: '$error');
    expect(backupErrorText(error), contains('La tablette est pleine'));
    expect(folder.existsSync(), isFalse);
  }, skip: File('/dev/full').existsSync() ? false : 'needs /dev/full (Linux)');

  test('too little free space: stopped before writing the .zip', () async {
    await fill();
    Object? error;
    try {
      await backup(freeBytes: 1000);
    } catch (e) {
      error = e;
    }
    expect(error, isA<BackupNoSpace>());
    expect(backupErrorText(error!), startsWith('Il manque environ 2'));
    expect(folder.existsSync(), isFalse);
  });

  test('cancelling stops the backup and leaves nothing', () async {
    await fill();
    for (final stage in [BackupStage.writing, BackupStage.checking]) {
      final cancellation = BackupCancellation();
      await expectLater(
        backup(
          cancellation: cancellation,
          onProgress: (p) {
            if (p.stage == stage) cancellation.cancel();
          },
        ),
        throwsA(isA<BackupCancelled>()),
      );
      expect(folder.existsSync(), isFalse);
    }
  });

  test('the last backup is remembered outside the database', () async {
    images.createSync();
    final log = BackupLog(images);
    expect(await log.read(), isNull);
    await log.write((at: now, delivery: BackupDelivery.shared));
    expect(await BackupLog(images).read(), (
      at: now,
      delivery: BackupDelivery.shared,
    ));
    File('${images.path}/backup_log.json').writeAsStringSync('{"at"');
    expect(await log.read(), isNull);
  });

  test('last backup in words', () {
    String text(DateTime at) =>
        lastBackupText((at: at, delivery: BackupDelivery.shared), now);
    expect(lastBackupText(null, now), 'aucune pour l’instant');
    expect(text(DateTime(2027, 1, 1, 9, 5)), 'aujourd’hui à 09:05, partagée');
    expect(text(DateTime(2026, 12, 31, 23)), 'hier à 23:00, partagée');
    expect(text(DateTime(2026, 12, 20, 23)), 'il y a 12 jours, partagée');
  });
}
