import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/features/steps/assembly_tree.dart';
import 'package:scaleshade/features/workbench/planning_layout.dart';

List<TreeStep> _steps(int count, {Set<int> starts = const {}}) => [
  for (var n = 1; n <= count; n++)
    (id: n * 10, number: n, startsSubassembly: starts.contains(n)),
];

TreeLink _link(int to, int from) => (stepId: to * 10, fromStepId: from * 10);

void main() {
  test('Audi: main line on top, 6–8 and 11 share the row below', () {
    final steps = _steps(12, starts: {6, 11});
    final tree = assemblyTree(steps, [_link(9, 8), _link(12, 11)]);
    final layout = PlanningLayout(AssemblyOrder(tree, steps, const {}));
    expect(layout.rowCount, 2);
    expect(layout.columnCount, 12);
    expect(
      [for (var n = 1; n <= 12; n++) layout.rowOf[n * 10]],
      [
        0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 1, 0, //
      ],
    );
    expect(layout.columnOf[90], 8);
  });

  test('moved after 4: 6–8 drawn in columns 4 to 6', () {
    final steps = _steps(12, starts: {6, 11});
    final tree = assemblyTree(steps, [_link(9, 8), _link(12, 11)]);
    final layout = PlanningLayout(AssemblyOrder(tree, steps, {60: 40}));
    expect(
      [layout.columnOf[60], layout.columnOf[80], layout.columnOf[50]],
      [4, 6, 7],
    );
  });

  test('overlapping sub-assemblies take another row', () {
    // 3–4 taken up at 9, 6–7 taken up at 8: their arrows overlap.
    final steps = _steps(10, starts: {3, 6});
    final tree = assemblyTree(steps, [_link(9, 4), _link(8, 7)]);
    final layout = PlanningLayout(AssemblyOrder(tree, steps, const {}));
    expect(layout.rowOf[30], 1);
    expect(layout.rowOf[60], 2);
    expect(layout.rowCount, 3);
  });

  test('a nested sub-assembly goes below the one taking it up', () {
    final steps = _steps(10, starts: {6, 7});
    final tree = assemblyTree(steps, [_link(8, 7), _link(9, 8)]);
    final layout = PlanningLayout(AssemblyOrder(tree, steps, const {}));
    expect([layout.rowOf[60], layout.rowOf[70], layout.rowOf[80]], [1, 2, 1]);
  });
}
