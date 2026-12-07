import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/core/theme/nuancier_style.dart';
import 'package:scaleshade/core/widgets/nuancier_buttons.dart';
import 'package:scaleshade/core/widgets/paint_card.dart';
import 'package:scaleshade/core/widgets/status_tag.dart';

Widget _host(Widget child) {
  return MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('SwatchButton calls onPressed and meets the 52 dp height', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(SwatchButton(label: 'Next', onPressed: () => taps++)),
    );
    await tester.tap(find.text('Next'));
    expect(taps, 1);
    expect(
      tester.getSize(find.byType(SwatchButton)).height,
      greaterThanOrEqualTo(NuancierMetrics.primaryMinHeight),
    );
  });

  testWidgets('UnderlineButton keeps the 44 px touch target', (tester) async {
    await tester.pumpWidget(
      _host(UnderlineButton(label: 'Done', onPressed: () {})),
    );
    final size = tester.getSize(find.byType(UnderlineButton));
    expect(size.height, greaterThanOrEqualTo(NuancierMetrics.minTouchTarget));
  });

  testWidgets('StatusTag shows its label and an icon', (tester) async {
    await tester.pumpWidget(
      _host(const StatusTag(tone: StatusTone.missing, label: 'Missing')),
    );
    expect(find.text('Missing'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  testWidgets('PaintCard exposes a full semantic label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 360,
          child: PaintCard(
            paintColor: Color(0xFF4B5320),
            brand: 'Vallejo',
            code: '70.893',
            name: 'US Dark Green',
            statusTone: StatusTone.inStock,
            statusLabel: 'In stock',
          ),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Vallejo, 70.893, US Dark Green, In stock'),
      findsOneWidget,
    );
    handle.dispose();
  });
}
