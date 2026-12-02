import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/app.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> disposeApp(WidgetTester tester) async {
    // Unmount so drift stream queries are cancelled before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const ScaleShadeApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Runs even when the test fails, so the suite never hangs.
    addTearDown(() => disposeApp(tester));
  }

  testWidgets('rail shows the four sections and opens Kits first', (
    tester,
  ) async {
    await pumpApp(tester);

    for (final label in ['Maquettes', 'Stock', 'Achats', 'Catalogue']) {
      expect(find.widgetWithText(NavigationRail, label), findsOneWidget);
    }
    expect(
      find.text('Vos maquettes et le stock de boîtes arriveront ici.'),
      findsOneWidget,
    );
  });

  testWidgets('tapping Stock shows the stock screen with live counts', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stock de peintures'), findsOneWidget);
    expect(find.text('0 référence · 0 pot'), findsOneWidget);
  });

  testWidgets('catalogue offers the brand ranges and a new range entry', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Catalogue'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une référence'));
    await tester.pumpAndSettle();

    // Tamiya is preselected: its range is proposed in the list.
    expect(
      find.widgetWithText(DropdownButtonFormField<String>, 'Acrylic Mini'),
      findsOneWidget,
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Nouvelle gamme').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nouvelle gamme'),
      'Acrylic Paint',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Code'), 'x-18');
    await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'Semi Gloss');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField).first, 'x18');
    await tester.pumpAndSettle();
    expect(find.text('Acrylic Paint'), findsOneWidget);
    expect(find.text('X-18'), findsOneWidget);
  });

  testWidgets('a whole brand can be deleted from the manage screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Catalogue'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gérer'));
    await tester.pumpAndSettle();

    expect(find.text('Gérer le catalogue'), findsOneWidget);
    expect(find.text('Gammes Tamiya'), findsOneWidget);
    expect(find.text('1 gamme · 12 références'), findsOneWidget);

    // Humbrol is the third brand: open its menu and delete it.
    await tester.tap(find.byTooltip('Actions').at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer la marque Humbrol ?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Humbrol'), findsNothing);
    expect(find.text('Marque Humbrol supprimée'), findsOneWidget);
  });

  testWidgets('adding another brand selects it without error', (tester) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Autre marque'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Ammo');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ammo'), findsOneWidget);
    expect(
      find.text('Aucune référence de cette marque dans le catalogue.'),
      findsOneWidget,
    );
  });

  testWidgets('adding two pots with Suivant then Terminé fills the stock', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Stock'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('1er ajout'), findsOneWidget);

    // First addition: Vallejo 70.950, two pots, usual colour.
    await tester.tap(find.text('Vallejo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Référence'),
      '70950',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('70.950'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(OutlinedButton, Icons.add));
    await tester.tap(find.text('Couleur habituelle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();

    // Brand stays selected: Vallejo results are listed again.
    expect(find.text('2e ajout · 1 déjà enregistré'), findsOneWidget);
    expect(find.text('70.951'), findsOneWidget);

    // Second addition, then back to the stock.
    await tester.enterText(
      find.widgetWithText(TextField, 'Référence'),
      '70951',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('70.951'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();

    expect(find.text('2 références · 3 pots'), findsOneWidget);
    expect(find.text('70.950'), findsOneWidget);
    expect(find.text('Oui'), findsOneWidget);
  });
}
