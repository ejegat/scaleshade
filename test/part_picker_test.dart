import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' show Part, Sprue;
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/placements/part_picker_dialog.dart';

void main() {
  const sprues = [
    Sprue(id: 1, kitId: 1, name: 'A', partCount: 60, copies: 1, sortOrder: 0),
    Sprue(id: 2, kitId: 1, name: 'B', partCount: 14, copies: 1, sortOrder: 1),
  ];

  /// The parts declared with sprue A: A1 to A60.
  final parts = [
    for (var n = 1; n <= 60; n++)
      Part(
        id: n,
        kitId: 1,
        sprueId: 1,
        number: n,
        reference: 'A$n',
        isUnused: false,
      ),
  ];

  /// Opens the part picker on a tablet-sized screen, with or without the
  /// on-screen keyboard taking the bottom of the screen.
  Future<void> openPicker(
    WidgetTester tester, {
    required double keyboard,
    List<Sprue> withSprues = sprues,
  }) async {
    tester.view.physicalSize = const Size(1472, 920);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showPartPicker(
                  context,
                  title: 'Pièce en couleur 1 (XF-62)',
                  sprues: withSprues,
                  parts: parts,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a sprue of 60 parts fits without overflow', (tester) async {
    await openPicker(tester, keyboard: 0);
    expect(tester.takeException(), isNull);
    expect(find.text('A1'), findsOneWidget);
  });

  testWidgets('typing a reference with the keyboard open does not overflow', (
    tester,
  ) async {
    await openPicker(tester, keyboard: 420);
    await tester.tap(find.text('Autre référence'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Référence de la pièce'), findsOneWidget);
  });

  testWidgets('no sprue declared, keyboard open: no overflow', (tester) async {
    await openPicker(tester, keyboard: 420, withSprues: const []);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a named sprue asks for the part number, kept with the sprue', (
    tester,
  ) async {
    PickedPart? picked;
    tester.view.physicalSize = const Size(1472, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => picked = await showPartPicker(
                  context,
                  title: 'Pièce en couleur A',
                  sprues: const [
                    Sprue(
                      id: 3,
                      kitId: 1,
                      name: 'Carrosserie',
                      partCount: 30,
                      copies: 1,
                      sortOrder: 0,
                    ),
                  ],
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Numéro de la pièce sur Carrosserie'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '26');
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    expect(picked, (reference: '26', sprue: 'Carrosserie'));
  });
}
