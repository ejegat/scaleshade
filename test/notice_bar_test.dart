import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/widgets/notice_bar.dart';

void main() {
  Future<ScaffoldMessengerState> pumpApp(WidgetTester tester) async {
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: key,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    return key.currentState!;
  }

  testWidgets('a notice with an undo button disappears after 6 s', (
    tester,
  ) async {
    final messenger = await pumpApp(tester);
    messenger.showNotice('Retiré.', onUndo: () {});
    await tester.pumpAndSettle();
    expect(find.text('Retiré.'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Retiré.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Retiré.'), findsNothing);
  });

  testWidgets('a new notice replaces the current one', (tester) async {
    final messenger = await pumpApp(tester);
    messenger.showNotice('Premier', onUndo: () {});
    await tester.pumpAndSettle();
    messenger.showNotice('Second');
    await tester.pumpAndSettle();
    expect(find.text('Premier'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });
}
