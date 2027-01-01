import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/app.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/core/database/database_provider.dart';
import 'package:scaleshade/core/files/photo_store.dart';
import 'package:scaleshade/core/navigation/home_shell.dart';

/// Rail labels measured with the real Inter font (the default test font draws
/// every letter as a full square). Kept in its own file: a loaded font stays
/// for the whole file.
void main() {
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final weight in [400, 500, 600]) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
    await inter.load();
  });

  testWidgets('rail labels fit one line with text enlarged to 1.3', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreProvider.overrideWith(
            (ref) async => PhotoStore(Directory.systemTemp),
          ),
        ],
        child: const ScaleShadeApp(),
      ),
    );
    await tester.pumpAndSettle();

    final rail = find.byKey(HomeShell.railKey);
    final railWidth = tester.getSize(rail).width;
    for (final label in [
      'Atelier',
      'Nuancier',
      'Apprentissage',
      'Sauvegarde',
    ]) {
      final text = find.descendant(of: rail, matching: find.text(label));
      final paragraph = tester.renderObject<RenderParagraph>(text);
      // The whole word fits, neither wrapped nor cut.
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      expect(
        paragraph.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: label,
      );
      expect(tester.getRect(text).width, lessThan(railWidth), reason: label);
    }

    // The whole rail still fits in 800 px, without scrolling (lot 18a).
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: rail, matching: find.byType(Scrollable)),
    );
    expect(scrollable.position.maxScrollExtent, 0);

    // Unmount so drift stream queries are cancelled before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
