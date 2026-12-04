import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/database/app_database.dart' show Sprue;
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/features/placements/part_picker_dialog.dart';

void main() {
  const sprues = [
    Sprue(id: 1, kitId: 1, letter: 'A', partCount: 60),
    Sprue(id: 2, kitId: 1, letter: 'B', partCount: 14),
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
}
