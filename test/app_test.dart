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
  }

  Future<void> disposeApp(WidgetTester tester) async {
    // Unmount so drift stream queries are cancelled before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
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

    await disposeApp(tester);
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

    await disposeApp(tester);
  });
}
