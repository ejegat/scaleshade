import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/features/kits/preparation.dart';

void main() {
  PreparationProgress progress({
    int pages = 0,
    int swatches = 0,
    int rowsToCheck = 0,
    int sprues = 0,
    int steps = 0,
    int proposedSteps = 0,
    int placements = 0,
  }) => preparationProgress(
    pages: pages,
    swatches: swatches,
    rowsToCheck: rowsToCheck,
    sprues: sprues,
    steps: steps,
    proposedSteps: proposedSteps,
    placements: placements,
  );

  test('a new kit starts with its notice', () {
    final p = progress();
    expect(p.done, isEmpty);
    expect(p.next, PrepStep.notice);
  });

  test('colours are done once the table has nothing left to check', () {
    expect(
      progress(pages: 11, swatches: 8, rowsToCheck: 6).next,
      PrepStep.colours,
    );
    expect(progress(pages: 11, swatches: 14).next, PrepStep.sprues);
  });

  test('steps still to check keep the steps to do', () {
    final p = progress(
      pages: 11,
      swatches: 14,
      sprues: 4,
      steps: 27,
      proposedSteps: 3,
    );
    expect(p.next, PrepStep.steps);
    expect(p.doneCount, 3);
  });

  test('the next step is the first one left, in order', () {
    // Sprues skipped: they come back first.
    final p = progress(pages: 11, swatches: 14, steps: 27, placements: 40);
    expect(p.next, PrepStep.sprues);
  });

  test('all done: nothing next, the palette is the final review', () {
    final p = progress(
      pages: 11,
      swatches: 14,
      sprues: 4,
      steps: 27,
      placements: 40,
    );
    expect(p.next, isNull);
    expect(p.doneCount, PrepStep.tracked.length);
    expect(PrepStep.tracked, isNot(contains(PrepStep.palette)));
  });
}
