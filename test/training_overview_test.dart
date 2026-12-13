import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleshade/core/database/app_database.dart';
import 'package:scaleshade/features/markers/training_boxes.dart';
import 'package:scaleshade/features/markers/training_overview.dart';
import 'package:scaleshade/features/markers/training_screen.dart';

PageTraining _page({
  int steps = 0,
  Set<int> unchecked = const {},
  List<String> parts = const [],
  int tableRows = 0,
  int tableToCheck = 0,
}) => PageTraining(
  pageId: 0,
  boxes: const [],
  checkedByHand: false,
  steps: steps,
  uncheckedStepIds: unchecked,
  partsWithoutBox: parts,
  stepsWithoutNumber: const [],
  tableRows: tableRows,
  tableRowsToCheck: tableToCheck,
);

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Kit kit() => Kit(
    id: 1,
    name: 'Shelby',
    manufacturer: 'Revell',
    reference: '07242',
    scale: '1/24',
    status: KitStatus.preparing,
    partNumbering: PartNumbering.values.first,
    groupDecalSessions: false,
    createdAt: DateTime(2026),
  );

  test('a kit summary counts each step once and leaves out the cover', () {
    final summary = summariseKit(kit(), 4, [
      // Cover.
      _page(),
      _page(tableRows: 3, tableToCheck: 1),
      // Step 7 runs over two pages.
      _page(steps: 2, unchecked: {6, 7}, parts: ['12']),
      _page(steps: 1, unchecked: {7}),
    ]);
    expect((summary.readyPages, summary.shownTotal), (0, 3));
    expect(summary.complete, isFalse);
    expect(
      leftToDo(summary),
      'tableau des couleurs : 1 ligne à vérifier ; 2 étapes à vérifier ; '
      '1 pièce sans repère encadré',
    );

    // A checked table alone does not make a complete notice.
    final table = summariseKit(kit(), 2, [_page(), _page(tableRows: 2)]);
    expect((table.readyPages, table.shownTotal), (1, 2));
    expect(table.complete, isFalse);
    expect(leftToDo(table), 'étapes pas encore découpées');

    final done = summariseKit(kit(), 3, [
      _page(),
      _page(tableRows: 2),
      _page(steps: 1),
    ]);
    expect((done.readyPages, done.shownTotal, done.complete), (2, 2, true));

    final empty = summariseKit(kit(), 5, [_page(), _page()]);
    expect((empty.shownTotal, empty.complete), (5, false));
    expect(leftToDo(empty), 'étapes pas encore découpées');
  });

  test('the overview lists only kits with a notice', () async {
    expect(await trainingOverview(db), isEmpty);
  });
}
