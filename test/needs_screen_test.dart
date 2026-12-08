import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/core/widgets/paint_card.dart';
import 'package:scaleshade/features/kits/kit_repository.dart';
import 'package:scaleshade/features/needs/needs_screen.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('add a paint and a consumable to a kit\'s needs', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final kitId = await KitRepository(db).addKit(
      name: 'Audi R8',
      manufacturer: 'Nunu Model',
      reference: 'PN24004',
      scale: '1/24',
      status: KitStatus.preparing,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: NeedsScreen(kitId: kitId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucun besoin pour l’instant'), findsOneWidget);

    // A paint of the catalogue, with a note.
    await tester.tap(find.text('Ajouter un besoin'));
    await tester.pumpAndSettle();
    expect(find.text('Tapez le code ou le nom de la peinture.'), findsOne);
    await tester.enterText(find.byType(TextField).first, 'XF-2');
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(PaintCard), matching: find.text('XF-2')),
    );
    await tester.enterText(find.byType(TextField).last, 'apprêt blanc');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    // A consumable named here.
    await tester.tap(find.text('Ajouter un besoin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consommable'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Mastic Tamiya');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    final needs = await db.select(db.kitExtraNeeds).get();
    expect(
      [for (final n in needs) (n.label, n.note)],
      [(null, 'apprêt blanc'), ('Mastic Tamiya', null)],
    );
    expect(find.text('AJOUTÉS À LA MAIN'), findsOneWidget);
    expect(find.text('Mastic Tamiya'), findsOneWidget);
    expect(find.text('Retirer'), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
