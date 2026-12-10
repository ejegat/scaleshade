/// Step references (ergonomics lot 7): a step takes up the sub-assembly
/// built at an earlier step, as the manual prints it (circled ③, arrow
/// « from step 3 »). Entered by hand with the « Étape » tool of the
/// placement screen; nothing is guessed. The assembly tree is deduced from
/// them (`assembly_tree.dart`, lot 8).
library;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import 'step_repository.dart' show ZoneRect;

/// Width of a new reference's box, as a fraction of the page width: about a
/// printed circled number. Its height makes it square on the page.
const stepLinkWidth = 0.045;

/// Why the step [typed] cannot be taken up by the step numbered [current]
/// in a manual of [stepCount] steps, or null when it can. [typed] is null
/// when nothing was typed.
String? stepLinkRefusal({
  required int? typed,
  required int current,
  required int stepCount,
}) {
  if (current <= 1) return 'L’étape 1 ne reprend aucune étape.';
  if (typed == null) return 'Tapez d’abord le numéro de l’étape reprise.';
  if (typed < 1 || typed > stepCount) {
    return 'Il n’y a pas d’étape $typed : la notice en compte $stepCount.';
  }
  if (typed >= current) {
    return current == 2
        ? 'Un renvoi reprend une étape antérieure : ici, seulement l’étape 1.'
        : 'Un renvoi reprend une étape antérieure : tapez un numéro de 1 à '
              '${current - 1}.';
  }
  return null;
}

/// True when the step a reference takes up no longer comes before the step
/// holding it (steps renumbered since): shown « à vérifier », kept.
bool isOutOfOrder(StepLink link, Map<int, int> numberOfStep) {
  final from = numberOfStep[link.fromStepId];
  final to = numberOfStep[link.stepId];
  return from == null || to == null || from >= to;
}

/// Reads and writes the step references and the « Sous-ensemble à part »
/// box of the steps.
class StepLinkRepository {
  const StepLinkRepository(this._db);

  final AppDatabase _db;

  /// References of a kit's steps, oldest first.
  Stream<List<StepLink>> watchLinks(int kitId) {
    final query =
        _db.select(_db.stepLinks).join([
            innerJoin(
              _db.buildSteps,
              _db.buildSteps.id.equalsExp(_db.stepLinks.stepId),
            ),
          ])
          ..where(_db.buildSteps.kitId.equals(kitId))
          ..orderBy([OrderingTerm.asc(_db.stepLinks.id)]);
    return query.watch().map(
      (rows) => [for (final r in rows) r.readTable(_db.stepLinks)],
    );
  }

  /// [stepId] takes up [fromStepId], printed on [pageId] in [box].
  /// The checks on the step numbers are the screen's ([stepLinkRefusal]).
  Future<int> addLink({
    required int stepId,
    required int fromStepId,
    required int pageId,
    required ZoneRect box,
  }) {
    if (stepId == fromStepId) {
      throw ArgumentError('A step cannot take itself up');
    }
    return _db
        .into(_db.stepLinks)
        .insert(
          StepLinksCompanion.insert(
            stepId: stepId,
            fromStepId: fromStepId,
            pageId: pageId,
            left: box.left,
            top: box.top,
            width: box.width,
            height: box.height,
          ),
        );
  }

  /// Puts back a reference removed (« Annuler »), with its id.
  Future<void> restoreLink(StepLink link) =>
      _db.into(_db.stepLinks).insert(link, mode: InsertMode.insertOrReplace);

  /// Moves or resizes the box of a reference.
  Future<void> updateBox(int linkId, ZoneRect box) =>
      (_db.update(_db.stepLinks)..where((l) => l.id.equals(linkId))).write(
        StepLinksCompanion(
          left: Value(box.left),
          top: Value(box.top),
          width: Value(box.width),
          height: Value(box.height),
        ),
      );

  Future<void> deleteLink(int linkId) =>
      (_db.delete(_db.stepLinks)..where((l) => l.id.equals(linkId))).go();

  /// The step starts a sub-assembly from loose parts, or goes on from the
  /// step before (then it is no longer built elsewhere, lot 8).
  Future<void> setStartsSubassembly(int stepId, bool starts) =>
      (_db.update(_db.buildSteps)..where((s) => s.id.equals(stepId))).write(
        BuildStepsCompanion(
          startsSubassembly: Value(starts),
          mountAfterStepId: starts ? const Value.absent() : const Value(null),
        ),
      );
}

final stepLinkRepositoryProvider = Provider<StepLinkRepository>(
  (ref) => StepLinkRepository(ref.watch(databaseProvider)),
);

/// Step references of one kit.
final stepLinksProvider = StreamProvider.family<List<StepLink>, int>(
  (ref, kitId) => ref.watch(stepLinkRepositoryProvider).watchLinks(kitId),
);

/// Box of [size] centred on [point], kept on the page.
ZoneRect boxAround(
  ({double x, double y}) point,
  ({double width, double height}) size,
) => (
  left: (point.x - size.width / 2).clamp(0.0, 1 - size.width),
  top: (point.y - size.height / 2).clamp(0.0, 1 - size.height),
  width: size.width,
  height: size.height,
);

/// [box] grown or shrunk by [factor] around its centre, kept on the page.
ZoneRect scaledBox(ZoneRect box, double factor) {
  final width = (box.width * factor).clamp(0.005, 0.3);
  final height = (box.height * factor).clamp(0.005, 0.3);
  return (
    left: (box.left + (box.width - width) / 2).clamp(0.0, 1 - width),
    top: (box.top + (box.height - height) / 2).clamp(0.0, 1 - height),
    width: width,
    height: height,
  );
}

/// What the workbench reminds on arriving at [step] (ergonomics lot 7): the
/// sub-assemblies it takes up, and whether it starts one apart.
List<String> stepReminders({
  required BuildStep step,
  required Iterable<StepLink> links,
  required Map<int, int> numberOfStep,
}) {
  final taken = {
    for (final l in links)
      if (l.stepId == step.id) ?numberOfStep[l.fromStepId],
  }.toList()..sort();
  return [
    for (final n in taken) 'Reprend l’étape $n : avoir le sous-ensemble prêt',
    if (step.startsSubassembly && step.number > 1)
      'Sous-ensemble : ne continue pas l’étape précédente',
  ];
}
