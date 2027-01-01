/// The session chosen in the « Séances » planning (ergonomics lot 17b): the
/// steps to assemble, the colours to paint, or the decals.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/paint_name.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/status_tag.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../shopping/shopping_screen.dart' show openShoppingList;
import '../steps/step_repository.dart';
import '../stock/pot_count.dart';
import 'ahead_panel.dart' show DecalSessionList;
import 'colour_session.dart';
import 'decal_session_screen.dart';
import 'decal_sessions.dart';
import 'finish_step.dart';
import 'kept_before.dart';
import 'planning_text.dart';
import 'session_plan.dart';
import 'session_progress.dart';
import 'session_suggestions.dart';
import 'workbench_providers.dart';

/// Suggestions shown in a session, the best first.
const _offersShown = 3;

const _secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);

class SessionPanel extends ConsumerWidget {
  const SessionPanel({
    super.key,
    required this.kitId,
    required this.sessions,
    required this.session,
    required this.onOpenStep,
    this.onFinishKit,
    this.next,
  });

  final int kitId;
  final SessionProgress sessions;

  /// Null for « Décalques ».
  final PlanSession? session;
  final void Function(int stepId) onOpenStep;
  final VoidCallback? onFinishKit;

  /// The session in progress, when it is another one.
  final ({String title, VoidCallback onOpen})? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = this.session;
    final (title, subtitle, content) = switch (session) {
      null => (
        'Décalques',
        '',
        [DecalSessionList(kitId: kitId, progress: sessions.progress)],
      ),
      AssemblySession() => (
        sessions.title(session),
        _assemblySubtitle(session),
        _assembly(context, ref, session),
      ),
      PaintingSession() => (
        sessions.title(session),
        'du clair au foncé',
        _painting(context, ref, session),
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: NuancierMetrics.gapL,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                Text(subtitle, style: _secondary),
              ],
            ),
            const SizedBox(height: NuancierMetrics.gapS),
            const Divider(height: 1, color: AppColors.borderLight),
            Expanded(
              child: ListView(
                key: const Key('session-content'),
                children: content,
              ),
            ),
            ..._footer(context, ref),
          ],
        ),
      ),
    );
  }

  String _assemblySubtitle(AssemblySession session) {
    final steps = session.steps;
    final done = steps.where(sessions.progress.isDone).length;
    return [
      if (sessions.isAhead(session) && done == 0)
        '${steps.length} étape${steps.length > 1 ? 's' : ''}'
      else
        '$done sur ${steps.length}',
      if (session.groups.any((g) => g.swatchId != null))
        'groupé par couleur à peindre ensuite',
    ].join(' · ');
  }

  /// The only main action, or what a later session waits for.
  List<Widget> _footer(BuildContext context, WidgetRef ref) {
    final session = this.session;
    const gap = SizedBox(height: NuancierMetrics.gapM);
    if (session != null && sessions.isAhead(session)) {
      final before = sessions.waitsFor(session);
      return [
        gap,
        Text(
          before == null ? '' : 'Attend ${sessions.title(before)}.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ];
    }
    final action = _mainAction(context, ref);
    final finish = onFinishKit;
    return [
      if (action != null) ...[
        gap,
        SwatchButton(
          label: action.label,
          icon: Icons.arrow_forward,
          onPressed: action.onPressed,
        ),
        // Steps all finished, with paint or decals left.
        if (finish != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: UnderlineButton(
              label: 'Marquer la maquette terminée',
              onPressed: finish,
            ),
          ),
      ] else if (finish != null) ...[
        gap,
        SwatchButton(
          label: 'Marquer la maquette terminée',
          icon: Icons.emoji_events_outlined,
          onPressed: finish,
        ),
      ],
    ];
  }

  ({String label, VoidCallback onPressed})? _mainAction(
    BuildContext context,
    WidgetRef ref,
  ) {
    final session = this.session;
    if (session != null && session == sessions.current) {
      switch (session) {
        case AssemblySession():
          final step = session.steps.firstWhere(
            (id) => !sessions.progress.isDone(id),
          );
          return (
            label: 'Ouvrir l’étape ${sessions.progress.numberOf(step)}',
            onPressed: () => onOpenStep(step),
          );
        case PaintingSession():
          final colour = sessions.firstColour(session);
          if (colour == null) {
            return (
              label: 'Voir la liste d’achats',
              onPressed: () => openShoppingList(context),
            );
          }
          final started = sessions.paintsOf(session).any(sessions.isPaintDone);
          return (
            label:
                '${started ? 'Continuer avec' : 'Commencer par'} '
                '${colourName(sessions.reviews[colour])}',
            onPressed: () => _openColour(context, colour),
          );
      }
    }
    if (next case final next?) {
      return (label: 'Passer à ${next.title}', onPressed: next.onOpen);
    }
    if (session == null) {
      final decals = ref
          .watch(decalSessionsProvider(kitId))
          .where((s) => !s.finished)
          .firstOrNull;
      if (decals != null) {
        return (
          label: 'Ouvrir la séance décalques',
          onPressed: () =>
              openDecalSession(context, kitId, decals.allStepIds.first),
        );
      }
    }
    return null;
  }

  void _openColour(BuildContext context, int swatchId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ColourSessionScreen(kitId: kitId, swatchId: swatchId),
        ),
      );

  // ------------------------------------------------------------- Assembly

  List<Widget> _assembly(
    BuildContext context,
    WidgetRef ref,
    AssemblySession session,
  ) => [
    for (final group in session.groups) ...[
      if (group.swatchId != null || session.groups.length > 1)
        _groupTitle(group),
      for (final id in group.steps) _step(context, ref, session, id),
    ],
    ..._offers(context, ref, session),
  ];

  /// « Monter d'abord, peindre ensuite » (lot 17c).
  List<Widget> _offers(
    BuildContext context,
    WidgetRef ref,
    AssemblySession session,
  ) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final kept = ref.watch(keptBeforeProvider(kitId)).value;
    if (scheme == null || kept == null || sessions.isFinished(session)) {
      return const [];
    }
    final repository = ref.read(mountFirstRepositoryProvider);
    final offers = offersLeft(
      sessions.mountFirstOffers,
      (offer) => isKeptBefore(kept, offer, scheme),
    ).where((o) => o.sessionNumber == session.number).take(_offersShown);
    return [
      for (final offer in offers)
        _Offer(
          key: Key('mount-first-${sessions.progress.numberOf(offer.end)}'),
          text: sessions.offerText(offer),
          accept: 'Monter ${sessions.offerSteps(offer)} d’abord',
          onAccept: () => _answer(
            context,
            repository.mountFirst(offer, scheme),
            '${_capital(sessions.offerSteps(offer, the: false))} : peinture en '
            '${colourName(sessions.reviews[offer.swatchId])} après montage',
          ),
          onRefuse: () => _answer(
            context,
            repository.keepBefore(offer, scheme),
            '${_capital(sessions.offerSteps(offer, the: false))} : peinture gardée '
            'avant montage',
          ),
        ),
    ];
  }

  Future<void> _answer(
    BuildContext context,
    Future<Undo> change,
    String done,
  ) async {
    // The offer, and maybe the panel, are gone once the change is made.
    final messenger = ScaffoldMessenger.of(context);
    final undo = await change;
    messenger.showNotice(done, onUndo: undo);
  }

  static String _capital(String text) =>
      text.replaceRange(0, 1, text[0].toUpperCase());

  Widget _groupTitle(AssemblyGroup group) {
    final review = sessions.reviews[group.swatchId];
    final count = group.steps.length;
    return Padding(
      padding: const EdgeInsets.only(top: NuancierMetrics.gapM, bottom: 2),
      child: Row(
        children: [
          if (group.swatchId != null) ...[
            ColourSquare(review?.color, width: 18, height: 18),
            const SizedBox(width: NuancierMetrics.gapS),
          ],
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: group.swatchId == null
                        ? 'Autres montages'
                        : 'Pour ${colourName(review)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (group.swatchId != null)
                    TextSpan(
                      text:
                          ' : $count étape${count > 1 ? 's' : ''}, puis '
                          '${switch (group.partCount) {
                            0 => 'un sous-ensemble à peindre',
                            1 => '1 pièce à peindre',
                            final n => '$n pièces en une séance',
                          }} (Peinture ${group.paintingNumber})',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                ],
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(
    BuildContext context,
    WidgetRef ref,
    AssemblySession session,
    int stepId,
  ) {
    final progress = sessions.progress;
    final number = progress.numberOf(stepId);
    final done = progress.isDone(stepId);
    // A later session has nothing to tick, but for a step that waits for
    // nothing any more: a paint to buy holds back only its own steps.
    final ready = sessions.isAhead(session) && progress.readyToMount(stepId);
    final canTick = done || ready || !sessions.isAhead(session);
    final parts = {for (final p in progress.partsOf(stepId)) p.partLabel};
    final taken = {
      for (final s in progress.tree.takenUpAt(stepId)) progress.numberOf(s.end),
    }.toList()..sort();
    final after = progress.afterSwatchesOf(stepId);
    final info = [
      if (parts.isNotEmpty)
        parts.length <= 6
            ? 'pièce${parts.length > 1 ? 's' : ''} ${parts.join(', ')}'
            : '${parts.length} pièces',
      if (taken.isNotEmpty)
        'reprend ${frenchList([for (final n in taken) '$n'])}',
      if (after.isNotEmpty)
        '${after.map((s) => s.manualCode).join(', ')} après montage',
    ].join(' · ');
    return _Row(
      key: Key('session-step-$number'),
      children: [
        SizedBox(
          width: NuancierMetrics.minTouchTarget,
          child: canTick
              ? Checkbox(
                  semanticLabel: 'Étape $number montée',
                  value: done,
                  onChanged: (_) => done
                      ? ref.read(stepRepositoryProvider).setDone(stepId, false)
                      : finishStep(context, ref, progress, stepId),
                )
              : null,
        ),
        const SizedBox(width: NuancierMetrics.gapXs),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Étape $number',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (info.isNotEmpty) Text(info, style: _secondary),
            ],
          ),
        ),
        if (ready)
          const Padding(
            padding: EdgeInsets.only(left: NuancierMetrics.gapS),
            child: StatusTag(tone: StatusTone.inStock, label: 'Prêt'),
          ),
        const SizedBox(width: NuancierMetrics.gapS),
        UnderlineButton(label: 'Ouvrir', onPressed: () => onOpenStep(stepId)),
      ],
    );
  }

  // ------------------------------------------------------------- Painting

  List<Widget> _painting(
    BuildContext context,
    WidgetRef ref,
    PaintingSession session,
  ) {
    final ordered = orderedPaints(ref, kitId);
    // The last painting holds nothing back.
    final unblocks = session.due.any(
      (c) => c.paints.any((p) => p.blocks.isNotEmpty),
    );
    return [
      for (final (title, note, colours) in [
        (unblocks ? 'Pour débloquer la suite' : 'À peindre', '', session.due),
        ('À prendre en avance', 'si la couleur est déjà sortie', session.ahead),
      ])
        if (colours.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: NuancierMetrics.gapM),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: [
                      '',
                      paintsText([for (final c in colours) ...c.paints]),
                      if (note.isNotEmpty) note,
                    ].join(' · '),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          for (final c in colours) _colour(context, c, ordered),
        ],
    ];
  }

  Widget _colour(
    BuildContext context,
    PaintingColour colour,
    bool Function(int swatchId) ordered,
  ) {
    final review = sessions.reviews[colour.swatchId];
    final code = review?.swatch.manualCode ?? '?';
    final name = review?.paint?.paint.name;
    final painted = colour.paints.where(sessions.isPaintDone).length;
    final total = colour.paints.length;
    final done = painted == total;
    final toBuy = !done && (review?.toBuy ?? false);
    return _Row(
      key: Key('session-colour-$code'),
      minHeight: 64,
      children: [
        ColourSquare(review?.color, width: 36, height: 48),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: code,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (name != null)
                      TextSpan(
                        text: ' ${paintNameAfterCode(code, name)}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
              Text(
                [
                  sessions.whereText(colour.paints),
                  painted > 0 && !done
                      ? '$painted sur $total peintes'
                      : paintsText(colour.paints),
                  ?sessions.heldText(colour.paints, toBuy: toBuy),
                ].join(' · '),
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapM),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: _stock(review, done: done, ordered: ordered),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        UnderlineButton(
          label: toBuy ? 'Achats' : 'Séance',
          onPressed: () => toBuy
              ? openShoppingList(context)
              : _openColour(context, colour.swatchId),
        ),
      ],
    );
  }

  Widget _stock(
    SwatchReview? review, {
    required bool done,
    required bool Function(int swatchId) ordered,
  }) {
    if (done) return const StatusTag(tone: StatusTone.inStock, label: 'Peinte');
    if (review == null) return const SizedBox();
    if (review.toBuy) {
      return ordered(review.swatch.id)
          ? const StatusTag(tone: StatusTone.ordered, label: 'Commandée')
          : const StatusTag(tone: StatusTone.missing, label: 'À acheter');
    }
    if (review.isUnlinkedCode) {
      return const Text('à lier au nuancier', style: _secondary);
    }
    final stock = review.paint?.stock;
    if (stock == null) return const SizedBox();
    return StatusTag(tone: stockTone(stock), label: stockText(stock));
  }
}

/// A suggestion at the bottom of an assembly session, with its two answers.
class _Offer extends StatelessWidget {
  const _Offer({
    super.key,
    required this.text,
    required this.accept,
    required this.onAccept,
    required this.onRefuse,
  });

  final String text;
  final String accept;
  final VoidCallback onAccept;
  final VoidCallback onRefuse;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: NuancierMetrics.gapM),
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(NuancierMetrics.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text),
        Wrap(
          spacing: 28,
          children: [
            UnderlineButton(label: accept, onPressed: onAccept),
            UnderlineButton(
              label: 'Garder la peinture avant',
              onPressed: onRefuse,
            ),
          ],
        ),
      ],
    ),
  );
}

/// A line of the session, underlined.
class _Row extends StatelessWidget {
  const _Row({super.key, required this.children, this.minHeight = 52});

  final List<Widget> children;
  final double minHeight;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: minHeight),
    padding: const EdgeInsets.symmetric(vertical: NuancierMetrics.gapXs),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.borderLight)),
    ),
    child: Row(children: children),
  );
}

/// The shade of a paint, white when it is not known.
class ColourSquare extends StatelessWidget {
  const ColourSquare(
    this.color, {
    super.key,
    required this.width,
    required this.height,
  });

  final int? color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color == null ? AppColors.surface : Color(color!),
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(NuancierMetrics.radius),
    ),
  );
}
