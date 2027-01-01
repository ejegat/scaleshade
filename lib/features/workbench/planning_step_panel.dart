/// The panel of the step chosen in the planning.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../shopping/shopping_screen.dart' show openShoppingList;
import '../steps/assembly_tree.dart';
import '../steps/step_repository.dart';
import 'ahead_panel.dart';
import 'decal_session_screen.dart';
import 'decal_sessions.dart';
import 'finish_step.dart';
import 'kit_progress.dart';
import 'workbench_providers.dart';
import 'planning_text.dart';
import 'planning_tree.dart';
import '../variants/variant_data.dart' show SwatchLabel, compareSwatches;

/// The chosen step: where it sits in the tree, its colours, the same
/// colours elsewhere, the place of its sub-assembly, « Marquer terminée ».
class PlanningStepPanel extends ConsumerWidget {
  const PlanningStepPanel({
    super.key,
    required this.kitId,
    required this.progress,
    required this.reviews,
    required this.stepId,
    required this.onOpenStep,
    required this.onSession,
    this.onFinishKit,
    this.filtered,
    this.onBackToColour,
    this.session,
    this.planned,
  });

  /// « Montage 2 »: the step's session of the plan, and the way to it.
  final ({String title, VoidCallback onOpen})? planned;

  /// The decal session the step is in, if it has decals (10c-2).
  final DecalSession? session;

  final int kitId;
  final KitProgress progress;
  final Map<int, SwatchReview> reviews;
  final int stepId;
  final void Function(int stepId) onOpenStep;

  /// Every step finished: « Marquer la maquette terminée » becomes the
  /// main action.
  final VoidCallback? onFinishKit;

  /// « Séance » of one of the step's colours (lot 8b).
  final void Function(int swatchId) onSession;

  /// The colour filtered, if any: a way back to its summary.
  final SwatchReview? filtered;
  final VoidCallback? onBackToColour;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = progress.stepOf(stepId)!.step;
    final number = step.number;
    final tree = progress.tree;
    final sub = tree.subassemblyOf(stepId);
    final current = progress.current?.step.id;
    final secondary = const TextStyle(
      fontSize: 13,
      color: AppColors.textSecondary,
    );

    final where = <String>[
      if (sub != null)
        '${stepId == sub.end && sub.steps.length > 1 ? 'Fin du sous-ensemble' : 'Sous-ensemble'} '
            '${subassemblySpan(progress, sub)} · ${takenText(progress, sub)}'
      else
        'Ligne principale',
      for (final taken in tree.takenUpAt(stepId))
        'Reprend le sous-ensemble ${subassemblySpan(progress, taken)}',
    ];
    final state = step.isDone
        ? 'Terminée'
        : stepId == current
        ? 'En cours'
        : 'À faire';
    final before = progress.unfinishedBefore(stepId);

    final open = onFinishKit == null
        ? SwatchButton(
            onPressed: () => onOpenStep(stepId),
            icon: Icons.arrow_forward,
            label: 'Ouvrir l’étape $number',
          )
        : UnderlineButton(
            onPressed: () => onOpenStep(stepId),
            label: 'Ouvrir l’étape $number',
          );
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Étape $number', style: Theme.of(context).textTheme.titleLarge),
        Text([state.toLowerCase(), ...where].join(' · '), style: secondary),
      ],
    );
    // The only primary action of the screen (lot 10), beside the title so
    // the colours keep the room below; under it when the panel is narrow.
    final buttons = <Widget>[
      if (!step.isDone)
        UnderlineButton(
          onPressed: () => finishStep(context, ref, progress, stepId),
          label: 'Marquer terminée',
        )
      else
        UnderlineButton(
          onPressed: () =>
              ref.read(stepRepositoryProvider).setDone(stepId, false),
          label: 'Rouvrir l’étape',
        ),
      open,
      if (onFinishKit case final finishKit?)
        SwatchButton(
          onPressed: finishKit,
          icon: Icons.emoji_events_outlined,
          label: 'Marquer la maquette terminée',
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NuancierMetrics.gapL + 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Beside the title when they fit (140 px kept for it), under
            // each other otherwise.
            LayoutBuilder(
              builder: (context, constraints) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: title),
                  const SizedBox(width: NuancierMetrics.gapM),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (constraints.maxWidth - 140).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: OverflowBar(
                      spacing: NuancierMetrics.gapL,
                      overflowSpacing: NuancierMetrics.gapS,
                      overflowAlignment: OverflowBarAlignment.end,
                      alignment: MainAxisAlignment.end,
                      children: buttons,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            Expanded(
              child: ListView(
                children: [
                  if (filtered case final colour?) ...[
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: UnderlineButton(
                        onPressed: onBackToColour,
                        icon: Icons.arrow_back,
                        label: 'Couleur ${colour.swatch.manualCode}',
                      ),
                    ),
                    const SizedBox(height: NuancierMetrics.gapS),
                  ],
                  if (planned case final planned?)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: UnderlineButton(
                        onPressed: planned.onOpen,
                        label: 'Séance : ${planned.title}',
                      ),
                    ),
                  if (progress.blockedBy(stepId).isNotEmpty) ...[
                    _blockedLine(context, ref),
                    const SizedBox(height: NuancierMetrics.gapM),
                  ] else if (progress.paintFree(stepId)) ...[
                    _assemblyLine(),
                    const SizedBox(height: NuancierMetrics.gapM),
                  ],
                  ..._unlinkedLine(ref),
                  ..._colours(context),
                  if (session case final s?) ...[
                    const SizedBox(height: NuancierMetrics.gapS),
                    _SessionLine(
                      session: s,
                      title: s.title(progress.numberOf),
                      onOpen: () => openDecalSession(context, kitId, stepId),
                    ),
                  ],
                  ..._sameColours(),
                  if (sub != null) _place(context, ref, sub),
                  if (!step.isDone && before.isNotEmpty) ...[
                    const SizedBox(height: NuancierMetrics.gapS),
                    Text(
                      'Possible dans n’importe quel ordre. '
                      '${frenchList([for (final s in before) '${s.step.number}'])} '
                      '${before.length == 1 ? 'n’est pas faite' : 'ne sont pas faites'} : '
                      'l’appli proposera de les valider aussi.',
                      style: secondary,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// « Prêt à monter : rien à peindre avant de monter » (lot 11), the
  /// colours painted after assembly, and what is still to paint before
  /// fitting a finished sub-assembly.
  Widget _assemblyLine() {
    final ready = progress.readyToMount(stepId);
    final after = progress.afterSwatchesOf(stepId);
    final due = progress.dueOnArrival(stepId);
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(assemblyIcon, size: 18, color: AppColors.text),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ready
                    ? 'Prêt à monter : rien à peindre avant de monter'
                    : 'Rien à peindre avant de monter',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (after.isNotEmpty)
                Text(
                  'Couleurs après montage : '
                  '${after.map((s) => s.manualCode).join(', ')}',
                  style: secondary,
                ),
              if (due.isNotEmpty)
                Text(
                  'Avant de la monter, peindre '
                  '${frenchList([for (final p in due) '${reviews[p.swatchId]?.swatch.manualCode ?? '?'} '
                        '(${p.partLabel}, après l’étape ${progress.dueStepOf(p)})'])}',
                  style: secondary,
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// « Bloquée : il manque 99 (avant montage) · 302 commandée » (lot 12),
  /// with « Voir la liste d'achats »: never a hard stop, « Ouvrir l'étape
  /// N » stays the main action.
  Widget _blockedLine(BuildContext context, WidgetRef ref) {
    final ordered = orderedPaints(ref, kitId);
    // One entry per colour and moment: « 99 (avant montage) ».
    final missing = <String>{};
    final onOrder = <String>{};
    for (final p in progress.blockedBy(stepId)) {
      final code = reviews[p.swatchId]?.swatch.manualCode ?? '?';
      final after = progress.paintAfterOf(p);
      final text =
          '$code (${after == null ? 'avant montage' : 'après l’étape ${progress.numberOf(after)}'})';
      (ordered(p.swatchId) ? onOrder : missing).add(text);
    }
    final parts = [
      if (missing.isNotEmpty) 'il manque ${frenchList(missing.toList())}',
      if (onOrder.isNotEmpty)
        '${frenchList(onOrder.toList())} '
            '${onOrder.length == 1 ? 'commandée' : 'commandées'}',
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            missing.isEmpty ? Icons.local_shipping_outlined : Icons.close,
            size: 18,
            color: missing.isEmpty ? AppColors.text : AppColors.missingText,
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: Text(
            'Bloquée : ${parts.join(' · ')}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        UnderlineButton(
          onPressed: () => openShoppingList(context),
          label: 'Voir la liste d’achats',
        ),
      ],
    );
  }

  /// « Code sans peinture : C215 » (lot 12): to link to the catalogue, not
  /// to buy, so it blocks nothing.
  List<Widget> _unlinkedLine(WidgetRef ref) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final codes = [
      for (final id in progress.swatchesOn(stepId))
        if (scheme?.byId[id] case final r? when r.isUnlinkedCode) r,
    ]..sort((a, b) => compareSwatches(a.swatch, b.swatch));
    if (codes.isEmpty) return const [];
    return [
      Text(
        '${codes.length == 1 ? 'Code sans peinture' : 'Codes sans peinture'} : '
        '${codes.map((r) => r.swatch.manualCode).join(', ')} · '
        'à lier au nuancier (Palette)',
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      const SizedBox(height: NuancierMetrics.gapM),
    ];
  }

  /// « avant montage », « après montage » or « après l'étape 9 ».
  String _timing(int? after) => switch (after) {
    null => 'avant montage',
    final id when id == stepId => 'après montage',
    final id => 'après l’étape ${progress.numberOf(id)}',
  };

  /// The colours of the step, by colour and moment: parts, or « marque
  /// sans pièce ».
  List<Widget> _colours(BuildContext context) {
    final groups = <(int, int?), List<String>>{};
    for (final p in progress.placementsOf(stepId)) {
      groups
          .putIfAbsent((p.swatchId, progress.paintAfterOf(p)), () => [])
          .add(p.partLabel);
    }
    for (final m in progress.marksOf(stepId)) {
      final list = groups.putIfAbsent((
        m.swatchId,
        progress.markPaintAfterOf(m),
      ), () => []);
      if (!list.contains('marque sans pièce')) list.add('marque sans pièce');
    }
    final keys = groups.keys.toList()
      ..sort(
        (a, b) => (reviews[a.$1]?.swatch.number ?? 0).compareTo(
          reviews[b.$1]?.swatch.number ?? 0,
        ),
      );
    final withSession = <int>{};
    return [
      Text(
        'Couleurs de l’étape',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      if (keys.isEmpty)
        const Text(
          'Aucune couleur posée à cette étape.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      for (final key in keys)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SwatchDot(
                number: reviews[key.$1]?.swatch.label ?? '?',
                color: reviews[key.$1]?.color,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      colourName(reviews[key.$1]),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${frenchList(groups[key]!)} · ${_timing(key.$2)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // One « Séance » per colour, on its first line.
              if (withSession.add(key.$1))
                UnderlineButton(
                  onPressed: () => onSession(key.$1),
                  label: 'Séance',
                ),
            ],
          ),
        ),
    ];
  }

  /// « H12 sert aussi à l'étape 4, en cours. »
  List<Widget> _sameColours() {
    final current = progress.current?.step.id;
    final lines = <String>[];
    final own = progress.swatchesOn(stepId).toList()
      ..sort(
        (a, b) => (reviews[a]?.swatch.number ?? 0).compareTo(
          reviews[b]?.swatch.number ?? 0,
        ),
      );
    for (final swatchId in own) {
      final others = [
        for (final s in progress.ordered)
          if (s.step.id != stepId &&
              !s.step.isDone &&
              progress.swatchesOn(s.step.id).contains(swatchId))
            s,
      ];
      if (others.isEmpty) continue;
      final code = reviews[swatchId]?.swatch.manualCode ?? '?';
      if (others.length == 1) {
        final s = others.single;
        lines.add(
          '$code sert aussi à l’étape ${s.step.number}'
          '${s.step.id == current ? ', en cours' : ''}.',
        );
      } else {
        final numbers = [
          for (final s in others)
            '${s.step.number}${s.step.id == current ? ' (en cours)' : ''}',
        ];
        lines.add('$code sert aussi aux étapes ${frenchList(numbers)}.');
      }
    }
    if (lines.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      for (final line in lines)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(line, style: const TextStyle(fontSize: 14)),
        ),
    ];
  }

  /// « Avancer le sous-ensemble 6–8 » : the places possible, before the step
  /// taking it up, from the step in progress on.
  Widget _place(BuildContext context, WidgetRef ref, Subassembly sub) {
    final order = progress.order;
    final block = progress.tree.blockOf(sub);
    if (block.every((id) => progress.isDone(id))) return const SizedBox();
    final manual = order.manualPlaceOf(sub);
    final placed = order.movedAfter(sub) ?? manual;
    final places = [
      for (final id in order.placesFor(sub))
        if (!progress.isDone(id) || id == manual || id == placed) id,
    ];
    if (places.length < 2) return const SizedBox();
    final span = subassemblySpan(progress, sub);
    final taker = progress.numberOf(sub.takenUpBy);

    Future<void> choose(int id) async {
      final repository = ref.read(stepRepositoryProvider);
      final previous = order.movedAfter(sub);
      await repository.setMountAfter(sub.start, id == manual ? null : id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showNotice(
        id == manual
            ? 'Sous-ensemble $span à sa place de la notice'
            : 'Sous-ensemble $span monté après l’étape '
                  '${progress.numberOf(id)}',
        onUndo: () => repository.setMountAfter(sub.start, previous),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Avancer le sous-ensemble $span',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, id) in places.indexed)
                PillButton(
                  label:
                      '${i == 0 ? 'Après l’étape' : 'Après'} '
                      '${progress.numberOf(id)}'
                      '${id == manual ? ' · notice' : ''}',
                  selected: id == placed,
                  onTap: () {
                    if (id != placed) choose(id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Seules les places avant l’étape $taker sont proposées.',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// « Séance décalques : étapes 5 à 7 · 3 / 8 posés » with « Séance ».
class _SessionLine extends StatelessWidget {
  const _SessionLine({
    required this.session,
    required this.title,
    required this.onOpen,
  });

  final DecalSession session;
  final String title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const DecalMark(size: 14),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Séance décalques',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text:
                      ' · $title · '
                      '${session.finished ? 'terminée' : '${session.done} / ${session.total} posés'}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        UnderlineButton(onPressed: onOpen, label: 'Séance'),
      ],
    );
  }
}
