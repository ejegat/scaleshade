/// Decal sessions of a kit (brick 10c-2, docs/specs_decalques.md §5), all
/// computed: every step with decals gets, after its painting, a session in
/// three moments (gloss varnish → decals → matt varnish); so does each
/// final marking. With « Regrouper les décalques » (`Kits.groupDecalSessions`),
/// the sessions of steps that follow each other in Eric's order make one,
/// after the last of them, and the final marking takes up the last session
/// when no assembly step comes between. Turning the option off gives one
/// session per step again: nothing is stored but the decals' states.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart'
    show ConsumableKind, DecalDamageOutcome;
import '../kits/kit_repository.dart';
import '../needs/kit_needs.dart';
import '../palette/scheme.dart';
import '../placements/decal_repository.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/marking_steps.dart';
import '../steps/step_repository.dart';
import '../stock/consumable_kinds.dart';
import 'decal_block.dart';
import 'workbench_providers.dart';

/// One decal session: assembly steps, a final marking, or both (grouped).
class DecalSession {
  const DecalSession({
    required this.stepIds,
    required this.decals,
    this.marking,
  });

  /// Assembly steps of the session, in Eric's order.
  final List<int> stepIds;

  /// The final marking of the session, if any.
  final StepWithZones? marking;

  /// Decals to lay in the session (those of the active scheme; a marker of
  /// the final marking linked to a step is laid with its step).
  final List<PlacedDecal> decals;

  int get total => decals.length;
  int get done => decals.where((d) => d.done).length;
  bool get finished => done == total;

  /// Decals damaged and painted instead: their colours are painted in the
  /// session, after the gloss varnish.
  int get paintedInstead =>
      decals.where((d) => d.outcome == DecalDamageOutcome.painted).length;

  /// Whether [stepId] (assembly or marking) is in the session.
  bool contains(int stepId) =>
      stepIds.contains(stepId) || marking?.step.id == stepId;

  /// Steps whose decals are laid in it, assembly then marking.
  List<int> get allStepIds => [...stepIds, ?marking?.step.id];

  /// « Étape 5 », « Étapes 5 à 7 », « Étapes 5, 6 et 9 », « Marquage final
  /// (B) », « Marquage final (B), avec l'étape 14 ».
  String title(int Function(int stepId) numberOf) {
    final numbers = [for (final id in stepIds) numberOf(id)];
    final steps = switch (numbers) {
      [] => null,
      [final n] => marking == null ? 'Étape $n' : 'l’étape $n',
      _ => '${marking == null ? 'Étapes' : 'les étapes'} ${_span(numbers)}',
    };
    if (marking case final m?) {
      final name = markingName(m.step.scheme);
      return steps == null ? name : '$name, avec $steps';
    }
    return steps!;
  }

  static String _span(List<int> numbers) {
    final sorted = [...numbers]..sort();
    final contiguous = [
      for (var i = 1; i < sorted.length; i++) sorted[i] - sorted[i - 1],
    ].every((d) => d == 1);
    return contiguous && sorted.length > 2
        ? '${sorted.first} à ${sorted.last}'
        : frenchList([for (final n in sorted) '$n']);
  }
}

/// The sessions of a kit: [ordered] assembly step ids in Eric's order,
/// [markings] the final markings shown (active scheme), [decals] every
/// decal placement of the kit, [scheme] the active scheme.
List<DecalSession> decalSessions({
  required List<int> ordered,
  required List<StepWithZones> markings,
  required List<PlacedDecal> decals,
  required String? scheme,
  required bool group,
}) {
  List<PlacedDecal> own(int stepId) => [
    for (final d in decalsOfStep(decals, stepId, scheme))
      if (!d.linked) d,
  ];
  final sessions = <DecalSession>[];
  int? previousIndex;
  for (final (i, id) in ordered.indexed) {
    final mine = own(id);
    if (mine.isEmpty) continue;
    final last = sessions.lastOrNull;
    if (group && last != null && previousIndex == i - 1) {
      sessions[sessions.length - 1] = DecalSession(
        stepIds: [...last.stepIds, id],
        decals: [...last.decals, ...mine],
      );
    } else {
      sessions.add(DecalSession(stepIds: [id], decals: mine));
    }
    previousIndex = i;
  }
  final markingSessions = [
    for (final m in markings)
      if (own(m.step.id) case final mine when mine.isNotEmpty)
        DecalSession(stepIds: const [], marking: m, decals: mine),
  ];
  // The final marking takes up the last session when it ends the assembly.
  if (group &&
      markingSessions.isNotEmpty &&
      sessions.isNotEmpty &&
      ordered.isNotEmpty &&
      sessions.last.stepIds.last == ordered.last) {
    final last = sessions.removeLast();
    final first = markingSessions.first;
    markingSessions[0] = DecalSession(
      stepIds: last.stepIds,
      marking: first.marking,
      decals: [...last.decals, ...first.decals],
    );
  }
  return [...sessions, ...markingSessions];
}

/// The final markings shown at the workbench: those of the active scheme
/// and those for all schemes.
List<StepWithZones> markingsOfScheme(
  List<StepWithZones> markings,
  String? scheme,
) => [
  for (final m in markings)
    if (m.step.scheme == null || scheme == null || m.step.scheme == scheme) m,
];

/// The decal sessions of a kit, kept up to date.
final decalSessionsProvider = Provider.family<List<DecalSession>, int>((
  ref,
  kitId,
) {
  final progress = ref.watch(kitProgressProvider(kitId));
  final scheme = ref.watch(resolvedSchemeProvider(kitId))?.scheme;
  final kit = ref
      .watch(kitsProvider)
      .value
      ?.where((k) => k.id == kitId)
      .firstOrNull;
  return decalSessions(
    ordered: [for (final s in progress.ordered) s.step.id],
    markings: markingsOfScheme(
      ref.watch(markingStepsProvider(kitId)).value ?? const [],
      scheme,
    ),
    decals: ref.watch(placedDecalsProvider(kitId)).value ?? const [],
    scheme: scheme,
    group: kit?.groupDecalSessions ?? false,
  );
});

/// Decal supplies (gloss varnish, matt varnish, softener) with no product
/// of their kind in stock (brick 10d, docs/specs_decalques.md §6): the
/// decal sessions are flagged, without blocking anything.
final missingDecalSuppliesProvider = Provider.family<List<ConsumableKind>, int>(
  (ref, kitId) =>
      ref.watch(kitNeedsProvider(kitId))?.missingSupplies ?? const [],
);

/// « vernis mat et assouplissant ».
String suppliesText(List<ConsumableKind> kinds) =>
    frenchList([for (final k in kinds) k.lowerLabel]);
