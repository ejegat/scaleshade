import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/core/widgets/nuancier_buttons.dart';
import 'package:scaleshade/features/backup/backup_controller.dart';
import 'package:scaleshade/features/backup/backup_device.dart';
import 'package:scaleshade/features/backup/backup_errors.dart';
import 'package:scaleshade/features/backup/backup_isolate.dart';
import 'package:scaleshade/features/backup/backup_log.dart';
import 'package:scaleshade/features/backup/backup_manifest.dart';
import 'package:scaleshade/features/backup/backup_screen.dart';
import 'package:scaleshade/features/backup/backup_service.dart';

class _Device extends BackupDevice {
  bool accepts = true;
  final calls = <String>[];

  @override
  Future<int?> freeBytes() async => null;

  @override
  Future<bool> save(File file) async {
    calls.add('save');
    return accepts;
  }

  @override
  Future<bool> share(File file) async {
    calls.add('share');
    return accepts;
  }
}

/// Keeps the date in memory: real files never answer in a widget test.
class _Log extends BackupLog {
  _Log() : super(Directory.systemTemp);

  LastBackup? last;

  @override
  Future<LastBackup?> read() async => last;

  @override
  Future<void> write(LastBackup value) async => last = value;
}

void main() {
  late Directory dir;
  late File file;
  late _Device device;
  late _Log log;
  late Completer<BackupResult> running;
  late void Function(BackupProgress) report;
  late BackupCancellation given;

  setUpAll(() async {
    // Real letter widths: the default test font draws full squares.
    final inter = FontLoader('Inter');
    for (final weight in [400, 500, 600]) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await inter.load();
  });

  setUp(() {
    dir = Directory.systemTemp.createTempSync('scaleshade_backup_screen');
    file = File('${dir.path}/scaleshade_sauvegarde_2027-01-01_1252.zip')
      ..writeAsBytesSync([1]);
    device = _Device();
    log = _Log();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    // Made here, in the test's own clock, not in setUp.
    running = Completer();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreProvider.overrideWith((ref) async => PhotoStore(dir)),
          backupFolderProvider.overrideWith((ref) async => dir),
          backupDeviceProvider.overrideWithValue(device),
          backupLogProvider.overrideWith((ref) async => log),
          backupContentProvider.overrideWith(
            (ref) => Stream.value((
              counts: (kits: 7, pages: 91, pots: 31),
              bytes: 62490000,
            )),
          ),
          backupRunnerProvider.overrideWithValue(({
            required db,
            required imagesRoot,
            required folder,
            onProgress,
            BackupCancellation? cancellation,
            freeBytes,
          }) {
            report = onProgress!;
            given = cancellation!;
            return running.future;
          }),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: BackupScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  BackupResult result({List<MissingImage> missing = const []}) => (
    file: file,
    size: 62000000,
    manifest: BackupManifest(
      appBuild: 35,
      schemaVersion: 40,
      createdAt: DateTime(2027, 1, 1, 12, 52),
      counts: (kits: 7, pages: 91, pots: 31),
      files: const {},
      missing: missing,
    ),
  );

  Future<void> start(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(SwatchButton, 'Sauvegarder'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('from the content to a saved file', (tester) async {
    await pump(tester);
    expect(find.text('aucune pour l’instant'), findsOneWidget);
    expect(
      find.text('7 maquettes, 91 pages, 31 pots, environ 62 Mo'),
      findsOneWidget,
    );
    expect(find.byType(SwatchButton), findsOneWidget);

    await start(tester);
    expect(find.text('Copie de la base…'), findsOneWidget);
    report((stage: BackupStage.writing, done: 34, total: 99));
    await tester.pump();
    expect(find.text('Fichier 34 sur 99'), findsOneWidget);
    report((stage: BackupStage.checking, done: 99, total: 99));
    await tester.pump();
    expect(find.text('Vérification : 99 sur 99'), findsOneWidget);

    running.complete(result());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Sauvegarde prête et vérifiée (62 Mo)'), findsOneWidget);
    expect(find.byType(SwatchButton), findsOneWidget);

    // Giving up in Android's picker leaves the date alone.
    device.accepts = false;
    await tester.tap(find.text('Enregistrer sur la tablette'));
    await tester.pumpAndSettle();
    expect(log.last, isNull);

    device.accepts = true;
    await tester.tap(find.text('Enregistrer sur la tablette'));
    await tester.pumpAndSettle();
    expect(find.text('Sauvegarde enregistrée.'), findsOneWidget);
    expect(find.textContaining(', enregistrée'), findsOneWidget);

    await tester.tap(find.text('Partager'));
    await tester.pumpAndSettle();
    expect(device.calls, ['save', 'save', 'share']);
    expect(log.last!.delivery, BackupDelivery.shared);
  });

  testWidgets('cancelling comes back to the start', (tester) async {
    await pump(tester);
    await start(tester);
    await tester.tap(find.text('Annuler'));
    await tester.pump();
    expect(given.isCancelled, isTrue);
    expect(find.text('Annulation…'), findsOneWidget);

    running.completeError(const BackupCancelled());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.widgetWithText(SwatchButton, 'Sauvegarder'), findsOneWidget);
  });

  testWidgets('a full disk is explained', (tester) async {
    await pump(tester);
    await start(tester);
    running.completeError(const BackupNoSpace());
    await tester.pumpAndSettle();
    expect(find.textContaining('La tablette est pleine'), findsOneWidget);
    expect(find.widgetWithText(SwatchButton, 'Sauvegarder'), findsOneWidget);
  });

  testWidgets('a file cleared by Android is not offered any more', (
    tester,
  ) async {
    await pump(tester);
    await start(tester);
    running.complete(result());
    await tester.pumpAndSettle();
    file.deleteSync();
    await tester.tap(find.text('Partager'));
    await tester.pumpAndSettle();
    expect(device.calls, isEmpty);
    expect(find.textContaining('fichier temporaire'), findsOneWidget);
  });

  testWidgets('missing images, with text enlarged to 1.3', (tester) async {
    await pump(tester, textScale: 1.3);
    await start(tester);
    running.complete(
      result(
        missing: const [
          (path: 'a.jpg', kit: 'Spitfire'),
          (path: 'b.jpg', kit: 'Spitfire'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Sauvegarde faite, 2 images introuvables (Spitfire)'),
      findsOneWidget,
    );
    for (final label in ['Partager', 'Refaire']) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.byType(UnderlineButton),
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
    }
  });
}
