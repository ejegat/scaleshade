import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/features/steps/assembly_tree.dart';

/// Steps 1 to [count], id = number × 10; [starts] tick « Sous-ensemble à
/// part ».
List<TreeStep> _steps(int count, {Set<int> starts = const {}}) => [
  for (var n = 1; n <= count; n++)
    (id: n * 10, number: n, startsSubassembly: starts.contains(n)),
];

/// Step [to] takes up step [from].
TreeLink _link(int to, int from) => (stepId: to * 10, fromStepId: from * 10);

List<int> _numbers(Iterable<int> ids) => [for (final id in ids) id ~/ 10];

void main() {
  test('Audi: 6–8 taken up at 9, 11 taken up at 12', () {
    final tree = assemblyTree(_steps(12, starts: {6, 11}), [
      _link(9, 8),
      _link(12, 11),
    ]);
    expect(_numbers(tree.mainLine), [1, 2, 3, 4, 5, 9, 10, 12]);
    expect(tree.subassemblies, hasLength(2));
    final [first, second] = tree.subassemblies;
    expect(_numbers(first.steps), [6, 7, 8]);
    expect(first.takenUpBy, 90);
    expect(_numbers(second.steps), [11]);
    expect(second.takenUpBy, 120);
    // 9 goes on from 5, the last step before the sub-assembly.
    expect(tree.previousOf(90), 50);
    expect(tree.previousOf(60), isNull);
    expect(tree.previousOf(70), 60);
    expect(tree.subassemblyOf(70), first);
    expect(tree.subassemblyOf(90), isNull);
  });

  test('prerequisites go back along the chain and into what is taken up', () {
    final tree = assemblyTree(_steps(12, starts: {6, 11}), [
      _link(9, 8),
      _link(12, 11),
    ]);
    expect(_numbers(tree.prerequisitesOf(80)), unorderedEquals([6, 7]));
    expect(_numbers(tree.prerequisitesOf(50)), unorderedEquals([1, 2, 3, 4]));
    expect(
      _numbers(tree.prerequisitesOf(90)),
      unorderedEquals([1, 2, 3, 4, 5, 6, 7, 8]),
    );
    expect(tree.prerequisitesOf(60), isEmpty);
  });

  test('a sub-assembly never taken up goes on from the step before', () {
    final tree = assemblyTree(_steps(5, starts: {3}), const []);
    expect(_numbers(tree.mainLine), [1, 2, 3, 4, 5]);
    expect(tree.subassemblies, isEmpty);
    expect(tree.previousOf(30), 20);
  });

  test('a reference to an earlier step: the steps after start apart', () {
    // 2 is taken up at 5: 3 cannot go on from it, it starts apart.
    final tree = assemblyTree(_steps(6), [_link(5, 2)]);
    expect(_numbers(tree.mainLine), [3, 4, 5, 6]);
    expect(_numbers(tree.subassemblies.single.steps), [1, 2]);
    expect(tree.previousOf(30), isNull);
    expect(tree.previousOf(50), 40);
  });

  test('Shelby (Revell): a reference on every step that assembles', () {
    final links = [
      for (final (to, from) in [
        (4, 3), (6, 5), (6, 4), (8, 7), (9, 6), (9, 8), (12, 10), //
        (12, 11), (15, 12), (15, 13), (15, 14), (18, 15), (18, 17), //
        (19, 18), (20, 9), (20, 19), (21, 16), (21, 20), (22, 16), //
        (22, 20), (24, 22), (24, 23), (25, 24), (26, 25), (27, 26), //
      ])
        _link(to, from),
    ];
    final tree = assemblyTree(_steps(27), links);
    expect(_numbers(tree.mainLine), [
      1, 2, 3, 4, 6, 9, 20, 21, 22, 24, 25, 26, 27, //
    ]);
    expect(
      [
        for (final s in tree.subassemblies)
          '${_numbers(s.steps)} → ${_numbers(s.takers)}',
      ],
      [
        '[5] → [6]',
        '[7, 8] → [9]',
        '[10, 12, 15, 18, 19] → [20]',
        '[11] → [12]',
        '[13] → [15]',
        '[14] → [15]',
        // Four wheels: fitted front at 21 and rear at 22.
        '[16] → [21, 22]',
        '[17] → [18]',
        '[23] → [24]',
      ],
    );
    // 22 goes on from 21; 20, taken up again, is a reminder only.
    expect(tree.previousOf(220), 210);
    expect(
      _numbers(tree.prerequisitesOf(90)),
      unorderedEquals([1, 2, 3, 4, 5, 6, 7, 8]),
    );
  });

  test('a reference to a later step is ignored', () {
    final tree = assemblyTree(_steps(6, starts: {3}), [_link(2, 4)]);
    expect(tree.subassemblies, isEmpty);
  });

  test('nested: 7 taken up at 8, which ends 6–8 taken up at 9', () {
    final tree = assemblyTree(_steps(10, starts: {6, 7}), [
      _link(8, 7),
      _link(9, 8),
    ]);
    expect(_numbers(tree.mainLine), [1, 2, 3, 4, 5, 9, 10]);
    final [outer, inner] = tree.subassemblies;
    expect(_numbers(outer.steps), [6, 8]);
    expect(_numbers(inner.steps), [7]);
    expect(inner.takenUpBy, 80);
    // 8 goes on from 6 and takes 7 up; moving 6–8 moves 7 too.
    expect(tree.previousOf(80), 60);
    expect(_numbers(tree.blockOf(outer)), unorderedEquals([6, 7, 8]));
    expect(_numbers(tree.prerequisitesOf(80)), unorderedEquals([6, 7]));
  });

  test('a one-step sub-assembly taken up by the next step', () {
    final tree = assemblyTree(_steps(4, starts: {2}), [_link(3, 2)]);
    expect(_numbers(tree.mainLine), [1, 3, 4]);
    expect(tree.previousOf(30), 10);
    expect(_numbers(tree.prerequisitesOf(30)), unorderedEquals([1, 2]));
  });

  test('a start never taken up around a closed one', () {
    // 3 starts but is never taken up; 5–6 is taken up at 7.
    final tree = assemblyTree(_steps(8, starts: {3, 5}), [_link(7, 6)]);
    expect(_numbers(tree.mainLine), [1, 2, 3, 4, 7, 8]);
    expect(_numbers(tree.subassemblies.single.steps), [5, 6]);
    expect(tree.previousOf(30), 20);
    expect(tree.previousOf(70), 40);
  });

  group('own assembly order', () {
    final steps = _steps(12, starts: {6, 11});
    final tree = assemblyTree(steps, [_link(9, 8), _link(12, 11)]);
    final sixToEight = tree.subassemblies.first;

    test('the manual order when nothing is moved', () {
      final order = AssemblyOrder(tree, steps, const {});
      expect(_numbers(order.steps), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
      expect(order.isManualOrder, isTrue);
    });

    test('places: the main line before the step taking 6–8 up', () {
      final order = AssemblyOrder(tree, steps, const {});
      expect(_numbers(order.placesFor(sixToEight)), [1, 2, 3, 4, 5]);
      expect(order.manualPlaceOf(sixToEight), 50);
      final eleven = tree.subassemblies.last;
      expect(_numbers(order.placesFor(eleven)), [1, 2, 3, 4, 5, 9, 10]);
      expect(order.manualPlaceOf(eleven), 100);
    });

    test('6–8 moved as a block after 4', () {
      final order = AssemblyOrder(tree, steps, {60: 40});
      expect(_numbers(order.steps), [1, 2, 3, 4, 6, 7, 8, 5, 9, 10, 11, 12]);
      expect(order.movedAfter(sixToEight), 40);
      expect(order.isManualOrder, isFalse);
      expect(order.indexOf(50), 7);
    });

    test('a place no longer possible reads as the manual order', () {
      // After 10: 9 takes 6–8 up, the sub-assembly must come before it.
      final order = AssemblyOrder(tree, steps, {60: 100});
      expect(_numbers(order.steps), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
      expect(order.movedAfter(sixToEight), isNull);
    });

    test('two sub-assemblies moved after the same step', () {
      final order = AssemblyOrder(tree, steps, {60: 20, 110: 20});
      expect(_numbers(order.steps), [1, 2, 11, 6, 7, 8, 3, 4, 5, 9, 10, 12]);
    });

    test('a nested sub-assembly moves with the one taking it up', () {
      final nestedSteps = _steps(10, starts: {6, 7});
      final nested = assemblyTree(nestedSteps, [_link(8, 7), _link(9, 8)]);
      final order = AssemblyOrder(nested, nestedSteps, {60: 30});
      expect(_numbers(order.steps), [1, 2, 3, 6, 7, 8, 4, 5, 9, 10]);
      // The inner one can only go after 6, in the chain taking it up.
      expect(_numbers(order.placesFor(nested.subassemblies.last)), [6]);
    });
  });
}
