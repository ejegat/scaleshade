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
import 'package:scaleshade/features/backup/backup_log.dart';
import 'package:scaleshade/features/backup/backup_manifest.dart';
import 'package:scaleshade/features/backup/backup_screen.dart';
import 'package:scaleshade/features/backup/data_host.dart';
import 'package:scaleshade/features/backup/data_swap.dart';
import 'package:scaleshade/features/backup/restore_controller.dart';

/// Records what the screen asks; files and isolates never answer in a
/// widget test (`restore_test.dart` covers them).
class _Controller extends RestoreController {
  static final calls = <String>[];
  static String? refusal;

  @override
  Future<File?> pick() async => File('chosen.zip');

  @override
  Future<RestoreCandidate?> inspect(File file) async {
    calls.add('inspect');
    if (refusal case final text?) {
      state = RestoreFailed(text);
      return null;
    }
    return (
      file: file,
      manifest: BackupManifest(
        appBuild: 35,
        schemaVersion: 40,
        createdAt: DateTime(2027, 1, 1, 14, 39),
        counts: (kits: 7, pages: 91, pots: 31),
        files: const {},
        missing: const [],
      ),
    );
  }

  @override
  Future<bool> prepare(RestoreCandidate candidate) async {
    calls.add('prepare');
    return true;
  }

  @override
  Future<void> discard(File file) async => calls.add('discard');

  @override
  Future<void> replace() async => calls.add('replace');

  @override
  Future<void> undo() async => calls.add('undo');

  @override
  Future<void> keep() async => calls.add('keep');
}

void main() {
  setUpAll(() async {
    // Real letter widths: the default test font draws full squares.
    final inter = FontLoader('Inter');
    for (final weight in [400, 500, 600]) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await inter.load();
  });

  setUp(() {
    _Controller.calls.clear();
    _Controller.refusal = null;
  });

  Future<void> pump(
    WidgetTester tester, {
    DateTime? restored,
    BackupCounts here = (kits: 8, pages: 95, pots: 33),
    double textScale = 1,
  }) async {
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
          photoStoreProvider.overrideWith(
            (ref) async => PhotoStore(Directory.systemTemp),
          ),
          lastBackupProvider.overrideWith(
            (ref) async =>
                (at: DateTime(2026, 12, 1), delivery: BackupDelivery.shared),
          ),
          backupContentProvider.overrideWith(
            (ref) => Stream.value((counts: here, bytes: 62490000)),
          ),
          restoredAtProvider.overrideWith((ref) async => restored),
          restoreControllerProvider.overrideWith(_Controller.new),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: BackupScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  const choose = 'Choisir une sauvegarde…';
  const confirm = 'Remplacer les données de la tablette';

  testWidgets('both states are compared before anything is replaced', (
    tester,
  ) async {
    await pump(tester, textScale: 1.3);
    // One main action on the screen.
    expect(find.byType(SwatchButton), findsOneWidget);
    expect(find.textContaining('Revenir'), findsNothing);

    await tap(tester, choose);
    for (final text in [
      'Sur la tablette',
      'Dans la sauvegarde',
      '01/01/2027 à 14:39',
      '95',
      '91',
      '33',
      '31',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tap(tester, 'Annuler');
    expect(_Controller.calls, ['inspect', 'discard']);

    _Controller.calls.clear();
    await tap(tester, choose);
    await tap(tester, confirm);
    expect(_Controller.calls, ['inspect', 'prepare', 'replace']);
  });

  testWidgets('no comparison on a new installation', (tester) async {
    await pump(tester, here: (kits: 0, pages: 0, pots: 0));
    await tap(tester, choose);
    expect(_Controller.calls, ['inspect', 'prepare', 'replace']);
  });

  testWidgets('a refused file is explained', (tester) async {
    _Controller.refusal = 'Sauvegarde abîmée : rien n’a été changé.';
    await pump(tester);
    await tap(tester, choose);
    expect(find.text(_Controller.refusal!), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(_Controller.calls, ['inspect']);
  });

  testWidgets('after a restore: come back or free the space, confirmed', (
    tester,
  ) async {
    await pump(tester, restored: DateTime(2027, 1, 1, 14, 10), textScale: 1.3);
    expect(find.text('Restauré le 01/01/2027 à 14:10'), findsOneWidget);

    await tap(tester, 'Revenir aux données d’avant');
    expect(find.textContaining('sera perdu'), findsOneWidget);
    await tap(tester, 'Annuler');
    expect(_Controller.calls, isEmpty);
    await tap(tester, 'Revenir aux données d’avant');
    await tap(tester, 'Revenir aux données d’avant');
    expect(_Controller.calls, ['undo']);

    await tap(tester, 'Tout est bon, libérer la place');
    await tap(tester, 'Libérer la place');
    expect(_Controller.calls, ['undo', 'keep']);

    // A new restore warns that this state of before goes.
    await tap(tester, choose);
    expect(
      find.text(
        'Celles d’avant la restauration du 01/01/2027 à 14:10 seront '
        'effacées.',
      ),
      findsOneWidget,
    );
  });

  group('DataHost', () {
    late Directory root;
    setUp(() {
      root = Directory.systemTemp.createTempSync('scaleshade_host');
      File('${root.path}/scaleshade.sqlite').writeAsStringSync('old');
    });
    tearDown(() => root.deleteSync(recursive: true));

    String live() => File('${root.path}/scaleshade.sqlite').readAsStringSync();

    /// The smallest "app": shows the start message.
    late WidgetRef ref;
    Widget host() => DataHost(
      root: root,
      child: Consumer(
        builder: (context, r, _) {
          ref = r;
          return Directionality(
            textDirection: TextDirection.ltr,
            child: Text('message: ${r.watch(startMessageProvider)}'),
          );
        },
      ),
    );

    void stage() => File('${stagingFolder(root).path}/scaleshade.sqlite')
      ..createSync(recursive: true)
      ..writeAsStringSync('new');

    Future<void> replace(
      WidgetTester tester,
      void Function(Directory) swap,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      final done = ref
          .read(dataReplacerProvider)
          .replace(db: db, swap: swap, done: 'restored');
      await tester.pumpAndSettle();
      await done;
      await tester.pumpAndSettle();
    }

    testWidgets('takes the screens away, swaps, and starts again', (
      tester,
    ) async {
      await tester.pumpWidget(host());
      expect(find.text('message: null'), findsOneWidget);
      stage();
      await replace(tester, (root) {
        expectSync(find.textContaining('message:'), findsNothing);
        swapInRestored(root, now: DateTime(2027));
      });
      expect(find.text('message: restored'), findsOneWidget);
      expect(live(), 'new');
    });

    testWidgets('a swap that fails is undone', (tester) async {
      await tester.pumpWidget(host());
      stage();
      await replace(
        tester,
        (root) => swapInRestored(
          root,
          now: DateTime(2027),
          onStep: (step) {
            if (step == 'commit') throw const FileSystemException('no');
          },
        ),
      );
      expect(find.textContaining('rien n’a été changé'), findsOneWidget);
      expect(live(), 'old');
    });

    testWidgets('an interrupted restore is put right at start, and said', (
      tester,
    ) async {
      stage();
      try {
        swapInRestored(
          root,
          now: DateTime(2027),
          onStep: (step) => step == 'commit' ? throw 'cut' : null,
        );
      } catch (_) {}
      expect(live(), 'new');
      await tester.pumpWidget(host());
      expect(
        find.textContaining('vos données d’avant sont revenues'),
        findsOneWidget,
      );
      expect(live(), 'old');
    });

    testWidgets('the app does not open on data it cannot put right', (
      tester,
    ) async {
      final journal = File('${root.path}/restore_journal.json')
        ..writeAsStringSync('{');
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      expect(find.textContaining('message:'), findsNothing);
      expect(find.textContaining('n’effacez pas l’appli'), findsOneWidget);
      expect(live(), 'old');

      journal.deleteSync();
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('message: null'), findsOneWidget);
    });
  });
}
