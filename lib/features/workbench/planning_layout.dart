/// Where each step of the assembly tree is drawn in the planning (screen
/// 8, ergonomics lot 8). Pure, nothing stored.
library;

import '../steps/assembly_tree.dart';

/// One column per step, in Eric's order; the main line on row 0, each
/// sub-assembly on a row below the chain taking it up, sharing a row with
/// others when they do not overlap. A sub-assembly's row runs from its
/// first column to the column of the step taking it up (the arrow).
class PlanningLayout {
  PlanningLayout._(this.columnOf, this.rowOf, this.rowOfSub, this.rowCount);

  factory PlanningLayout(AssemblyOrder order) {
    final tree = order.tree;
    final columnOf = {for (final id in order.steps) id: order.indexOf(id)};
    final rowOf = {for (final id in tree.mainLine) id: 0};
    final rowOfSub = <Subassembly, int>{};
    final spans = <int, List<(int, int)>>{};
    var rowCount = 1;

    // Chains taking others up come first: their row is known.
    final subs = [...tree.subassemblies];
    int depth(Subassembly s) {
      final outer = tree.subassemblyOf(s.takenUpBy);
      return outer == null ? 0 : depth(outer) + 1;
    }

    subs.sort((a, b) {
      final byDepth = depth(a).compareTo(depth(b));
      if (byDepth != 0) return byDepth;
      return columnOf[a.start]!.compareTo(columnOf[b.start]!);
    });
    for (final sub in subs) {
      final first = sub.steps.map((id) => columnOf[id]!).reduce(_min);
      // Its arrows run to the last step taking it up.
      final span = (
        first,
        sub.takers.map((id) => columnOf[id]!).reduce((a, b) => a > b ? a : b),
      );
      final outer = tree.subassemblyOf(sub.takenUpBy);
      var row = (outer == null ? 0 : rowOfSub[outer]!) + 1;
      while ((spans[row] ?? const []).any((s) => _overlap(s, span))) {
        row++;
      }
      spans.putIfAbsent(row, () => []).add(span);
      rowOfSub[sub] = row;
      for (final id in sub.steps) {
        rowOf[id] = row;
      }
      if (row + 1 > rowCount) rowCount = row + 1;
    }
    return PlanningLayout._(columnOf, rowOf, rowOfSub, rowCount);
  }

  /// Column of each step, by id.
  final Map<int, int> columnOf;

  /// Row of each step, by id: 0 for the main line.
  final Map<int, int> rowOf;

  /// Row of each sub-assembly.
  final Map<Subassembly, int> rowOfSub;
  final int rowCount;

  int get columnCount => columnOf.length;

  static int _min(int a, int b) => a < b ? a : b;

  static bool _overlap((int, int) a, (int, int) b) =>
      a.$1 <= b.$2 && b.$1 <= a.$2;
}
