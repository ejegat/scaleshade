import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/theme/app_theme.dart';
import 'package:scaleshade/core/theme/nuancier_style.dart';
import 'package:scaleshade/core/widgets/filter_tabs.dart';
import 'package:scaleshade/core/widgets/nuancier_counter.dart';

Widget _host(Widget child) {
  return MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('NuancierCounter increments, decrements and stays 44 px high', (
    tester,
  ) async {
    var value = 2;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => NuancierCounter(
            value: value,
            onDecrement: value > 0 ? () => setState(() => value--) : null,
            onIncrement: () => setState(() => value++),
            decrementLabel: 'Remove a closed pot',
            incrementLabel: 'Add a closed pot',
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    expect(
      tester.getSize(find.byType(NuancierCounter)).height,
      NuancierMetrics.minTouchTarget,
    );
  });

  testWidgets('FilterTabs reports the tapped value', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _host(
        FilterTabs<String>(
          options: const [
            FilterOption('all', 'All brands'),
            FilterOption('tamiya', 'Tamiya'),
          ],
          selected: 'all',
          onSelected: (v) => picked = v,
        ),
      ),
    );
    await tester.tap(find.text('Tamiya'));
    expect(picked, 'tamiya');
  });
}
