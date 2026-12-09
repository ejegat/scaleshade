import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scaleshade/core/widgets/zoom_scope.dart';

void main() {
  testWidgets('ZoomScope gives the current zoom and rebuilds on change', (
    tester,
  ) async {
    final controller = TransformationController();
    addTearDown(controller.dispose);
    final seen = <double>[];
    await tester.pumpWidget(
      ZoomScope(
        controller: controller,
        child: Builder(
          builder: (context) {
            seen.add(ZoomScope.of(context));
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.last, 1);

    controller.value = Matrix4.diagonal3Values(3, 3, 1);
    await tester.pump();
    expect(seen.last, 3);
  });

  testWidgets('ZoomScope.of is 1 outside a scope', (tester) async {
    late double zoom;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          zoom = ZoomScope.of(context);
          return const SizedBox();
        },
      ),
    );
    expect(zoom, 1);
  });
}
