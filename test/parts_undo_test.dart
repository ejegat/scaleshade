import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' hide Paint;
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/parts/parts_repository.dart';
import 'package:scaleshade/features/parts/parts_screen.dart';

/// « Annuler » after a part or a sprue was removed, then declared again by
/// hand (lot 16): it says so instead of failing without a word.
void main() {
  late AppDatabase db;
  late PartsRepository parts;
  late int kitId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    parts = PartsRepository(db);
    kitId = await KitRepository(db).addKit(
      name: 'Audi',
      manufacturer: 'Platz',
      reference: 'PN24001',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    await parts.setNumbering(kitId, PartNumbering.bySprue);
    await parts.addSprue(kitId, 'A', 3);
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: PartsScreen(kitId: kitId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  Future<void> removeA2(WidgetTester tester) async {
    await tester.tap(find.text('A2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer la pièce'));
    await tester.pumpAndSettle();
    expect(find.text('Pièce A2 retirée.'), findsOneWidget);
  }

  Future<List<String>> references(WidgetTester tester) async =>
      (await tester.runAsync(
        () async => [
          for (final p in await db.select(db.parts).get()) p.reference,
        ],
      ))!;

  testWidgets('a part removed comes back', (tester) async {
    await open(tester);
    await removeA2(tester);
    expect(await references(tester), isNot(contains('A2')));
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(await references(tester), contains('A2'));
  });

  testWidgets('a part declared again meanwhile: a message', (tester) async {
    await open(tester);
    await removeA2(tester);
    await tester.runAsync(() async {
      final sprue = await db.select(db.sprues).getSingle();
      await parts.addPart(kitId, sprueId: sprue.id, number: 2);
    });
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('La pièce A2 existe déjà.'), findsOneWidget);
    expect((await references(tester)).where((r) => r == 'A2'), hasLength(1));
  });

  testWidgets('a sprue declared again meanwhile: a message', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Supprimer Grappe A'));
    await tester.pumpAndSettle();
    expect(find.text('Grappe A supprimée.'), findsOneWidget);
    await tester.runAsync(() => parts.addSprue(kitId, 'A', 3));
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Cette grappe est déjà déclarée.'), findsOneWidget);
  });
}
