import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/features/steps/steps_screen.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('change a step number', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final kitId = await db
        .into(db.kits)
        .insert(
          KitsCompanion.insert(
            name: 'BMW',
            manufacturer: 'NuNu',
            reference: '1',
            scale: '1/24',
          ),
        );
    final pageId = await db
        .into(db.manualPages)
        .insert(
          ManualPagesCompanion.insert(
            kitId: kitId,
            pageNumber: 1,
            imagePath: 'manual_pages/missing.jpg',
            imageWidth: const Value(1000),
            imageHeight: const Value(1400),
          ),
        );
    final ids = <int>[];
    for (var n = 1; n <= 3; n++) {
      final id = await db
          .into(db.buildSteps)
          .insert(BuildStepsCompanion.insert(kitId: kitId, number: n));
      ids.add(id);
      await db
          .into(db.stepZones)
          .insert(
            StepZonesCompanion.insert(
              stepId: id,
              pageId: pageId,
              left: 0.1,
              top: 0.1 + n * 0.2,
              width: 0.8,
              height: 0.15,
            ),
          );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreProvider.overrideWith(
            (ref) async => PhotoStore(Directory.systemTemp),
          ),
        ],
        child: MaterialApp(
          home: StepsScreen(kitId: kitId, initialPageId: pageId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions de l’étape').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Changer le numéro'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '3');
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    final steps = await db.select(db.buildSteps).get();
    expect(
      {for (final s in steps) s.id: s.number},
      {ids[0]: 3, ids[1]: 1, ids[2]: 2},
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
