/// Where a kit stands in its plan of sessions (ergonomics lot 17b): the
/// session in progress, what is done in each, and their words. Computed,
/// nothing stored.
library;

import '../palette/palette_review.dart';
import '../placements/placement_summary.dart' show frenchList;
import 'kit_progress.dart';
import 'planning_text.dart' show colourName;
import 'session_plan.dart';
import 'session_suggestions.dart';
import 'session_tasks.dart';

class SessionProgress {
  SessionProgress(this.progress, this.reviews, this.memory)
    : plan = sessionPlanOf(progress, reviews: reviews, memory: memory);

  final KitProgress progress;
  final Map<int, SwatchReview> reviews;

  /// What was left when the workbench was opened.
  final SessionMemory memory;
  final SessionPlan plan;

  late final Set<int> _paintedColours = {
    for (final s in progress.steps)
      for (final p in progress.placementsOf(s.step.id))
        if (p.isPainted) p.id,
  };
  late final Set<int> _paintedMarks = {
    for (final s in progress.steps)
      for (final m in progress.marksOf(s.step.id))
        if (progress.isMarkDone(m)) m.id,
  };

  bool isPaintDone(PlanPaint paint) => paint.markId == null
      ? _paintedColours.contains(paint.colourId)
      : _paintedMarks.contains(paint.markId);

  bool isFinished(PlanSession session) => switch (session) {
    AssemblySession() => session.steps.every(progress.isDone),
    PaintingSession() => paintsOf(session).every(isPaintDone),
  };

  /// The first session not finished; null when nothing is left.
  late final PlanSession? current = plan.sessions
      .where((s) => !isFinished(s))
      .firstOrNull;

  /// Not finished, and after the one in progress.
  bool isAhead(PlanSession session) =>
      session != current && !isFinished(session);

  /// The session to finish just before [session]; null when there is none.
  PlanSession? waitsFor(PlanSession session) => plan.sessions
      .takeWhile((s) => s != session)
      .where((s) => !isFinished(s))
      .lastOrNull;

  /// The assembly session of a step; null when it is not in the plan.
  AssemblySession? sessionOfStep(int stepId) => _sessionOfStep[stepId];
  late final Map<int, AssemblySession> _sessionOfStep = {
    for (final s in plan.sessions.whereType<AssemblySession>())
      for (final id in s.steps) id: s,
  };

  /// No step was finished yet when the workbench was opened.
  late final bool _fromScratch = progress.steps.every(
    (s) => !s.step.isDone || memory.steps.contains(s.step.id),
  );

  /// « Montage de départ », « Montage 2 », « Peinture 1 ».
  String title(PlanSession session) => switch (session) {
    AssemblySession(number: 1) when _fromScratch => 'Montage de départ',
    AssemblySession(:final number) => 'Montage $number',
    PaintingSession(:final number) => 'Peinture $number',
  };

  /// The colours of a painting session, due ones first, once each.
  List<int> swatchesOf(PaintingSession session) => {
    for (final c in [...session.due, ...session.ahead]) c.swatchId,
  }.toList();

  List<PlanPaint> paintsOf(PaintingSession session) => [
    for (final c in [...session.due, ...session.ahead]) ...c.paints,
  ];

  /// Colours of the session still to paint with a paint to buy.
  List<int> toBuy(PaintingSession session) => [
    for (final id in swatchesOf(session))
      if ((reviews[id]?.toBuy ?? false) &&
          paintsOf(session).any((p) => p.swatchId == id && !isPaintDone(p)))
        id,
  ];

  /// The colour to start with: the first one left that can be painted now.
  int? firstColour(PaintingSession session) => swatchesOf(session)
      .where(
        (id) =>
            !(reviews[id]?.toBuy ?? false) &&
            paintsOf(session).any((p) => p.swatchId == id && !isPaintDone(p)),
      )
      .firstOrNull;

  /// What is worth assembling before painting (lot 17c), refused or not.
  late final List<MountFirst> mountFirstOffers = mountFirst(this);

  /// « l'étape 11 », « les étapes 7 et 8 ».
  String offerSteps(MountFirst offer, {bool the = true}) =>
      stepsText(offer.steps.map(progress.numberOf), the: the);

  /// « Les 2 pièces de l'étape 11 se peignent toutes en H12 noir. Montée
  /// d'abord : 5 séances au lieu de 7, 12 étapes avancent. »
  String offerText(MountFirst offer) {
    final steps = offerSteps(offer);
    final of = offer.isSubassembly ? 'des${steps.substring(3)}' : 'de $steps';
    final colour = colourName(reviews[offer.swatchId]);
    final parts = offer.partCount == 1
        ? 'La seule pièce $of se peint en $colour.'
        : 'Les ${offer.partCount} pièces $of se peignent toutes en $colour.';
    final others = offer.advanced.difference(offer.steps.toSet()).length;
    final gain = [
      if (offer.sessionsSaved > 0)
        '${offer.sessionsAfter} séance${offer.sessionsAfter > 1 ? 's' : ''} '
            'au lieu de ${offer.sessionsBefore}',
      if (others > 0)
        others == 1 ? '1 autre étape avance' : '$others autres étapes avancent',
    ].join(', ');
    final (them, their) = offer.isSubassembly ? ('les', 'leur') : ('la', 'son');
    return gain.isEmpty
        ? '$parts ${them == 'la' ? 'La' : 'Les'} monter d’abord et $them peindre ensuite avance '
              '$their montage.'
        : '$parts ${them == 'la' ? 'La' : 'Les'} monter d’abord : $gain.';
  }

  /// Steps that wait for [paints], by number.
  List<int> blockedBy(Iterable<PlanPaint> paints) => {
    for (final p in paints)
      for (final id in p.blocks)
        if (!progress.isDone(id)) progress.numberOf(id),
  }.toList()..sort();

  /// « débloque l'étape 5 », « bloque l'étape 8 » for a paint [toBuy]; less
  /// when they are the very steps of the parts, just named.
  String? heldText(List<PlanPaint> paints, {required bool toBuy}) {
    final left = [
      for (final p in paints)
        if (!isPaintDone(p)) p,
    ];
    final held = blockedBy(left);
    if (held.isEmpty) return null;
    final named =
        paints.every((p) => p.afterStepId == null) &&
        {for (final p in paints) progress.numberOf(p.stepId)}.length ==
            held.length;
    if (named && !toBuy) return null;
    final steps = named
        ? (held.length == 1 ? 'cette étape' : 'ces étapes')
        : stepsText(held, the: true);
    return '${toBuy ? 'bloque' : 'débloque'} $steps';
  }

  /// « Étapes 3 et 4 après montage · étapes 5 et 6 sur grappe ».
  String whereText(List<PlanPaint> paints) {
    final after = <int>{}, before = <int>{}, marks = <int>{};
    for (final p in paints) {
      if (p.afterStepId case final id?) {
        after.add(progress.numberOf(id));
      } else {
        (p.markId == null ? before : marks).add(progress.numberOf(p.stepId));
      }
    }
    final text = [
      if (after.isNotEmpty) '${stepsText(after)} après montage',
      if (before.isNotEmpty) '${stepsText(before)} sur grappe',
      if (marks.isNotEmpty)
        'sous-ensemble avant ${stepsText(marks, the: true)}',
    ].join(' · ');
    return text.replaceRange(0, 1, text[0].toUpperCase());
  }
}

/// « étape 7 », « étapes 1, 3 et 4 », « étapes 2 à 8 et 11 »; with [the]
/// « l'étape 7 ».
String stepsText(Iterable<int> numbers, {bool the = false}) {
  final sorted = {...numbers}.toList()..sort();
  if (sorted.length == 1) return '${the ? 'l’' : ''}étape ${sorted.single}';
  // Three in a row or more read « 2 à 8 ».
  final spans = <String>[];
  for (var i = 0; i < sorted.length;) {
    var end = i;
    while (end + 1 < sorted.length && sorted[end + 1] == sorted[end] + 1) {
      end++;
    }
    if (end - i < 2) end = i;
    spans.add(end == i ? '${sorted[i]}' : '${sorted[i]} à ${sorted[end]}');
    i = end + 1;
  }
  return '${the ? 'les ' : ''}étapes ${frenchList(spans)}';
}

/// « 24 pièces », « 24 pièces et 1 marque », « 2 marques ».
String paintsText(Iterable<PlanPaint> paints) {
  final parts = {for (final p in paints) ?p.placementId}.length;
  final marks = {for (final p in paints) ?p.markId}.length;
  return [
    if (parts > 0) '$parts pièce${parts > 1 ? 's' : ''}',
    if (marks > 0) '$marks marque${marks > 1 ? 's' : ''}',
  ].join(' et ');
}
