/// « Planning » tab of screen 8 (ergonomics lot 8): the assembly tree,
/// Eric's own order and the panel of the step chosen.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/assembly_tree.dart';
import '../steps/step_repository.dart';
import 'colour_session.dart';
import 'finish_step.dart';
import 'kit_progress.dart';
import 'planning_layout.dart';
import 'workbench_providers.dart';

/// Size of a step's box and spacing of the tree.
const _boxWidth = 52.0;
const _boxHeight = 64.0;
const _columnPitch = 61.0;
const _rowPitch = 114.0;

/// Room above the main line, for « en cours ».
const _top = 18.0;

double _left(int column) => column * _columnPitch;
double _topOf(int row) => _top + row * _rowPitch;

/// « 6–8 », or « 11 » for a one-step sub-assembly.
String _span(KitProgress progress, Subassembly sub) {
  final numbers = [for (final id in sub.steps) progress.numberOf(id)]..sort();
  return numbers.length == 1
      ? '${numbers.single}'
      : '${numbers.first}–${numbers.last}';
}

/// « repris à l'étape 9 », « repris aux étapes 21 et 22 ».
String _takenText(KitProgress progress, Subassembly sub) {
  final numbers = [for (final t in sub.takers) '${progress.numberOf(t)}'];
  return numbers.length == 1
      ? 'repris à l’étape ${numbers.single}'
      : 'repris aux étapes ${frenchList(numbers)}';
}

/// The tree on the left, the chosen step's panel on the right.
class PlanningView extends ConsumerStatefulWidget {
  const PlanningView({
    super.key,
    required this.kitId,
    required this.onOpenStep,
    this.initialStepId,
  });

  final int kitId;

  /// Step chosen at first; null for the step in progress.
  final int? initialStepId;

  /// « Ouvrir l'étape N ».
  final void Function(int stepId) onOpenStep;

  @override
  ConsumerState<PlanningView> createState() => _PlanningViewState();
}

class _PlanningViewState extends ConsumerState<PlanningView> {
  int? _chosen;

  /// Colour filter: steps using it stand out (lot 8b).
  int? _swatchId;

  /// The panel shows the filtered colour rather than the chosen step.
  bool _onColour = false;
  final _scroll = ScrollController();
  bool _scrolled = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// At opening, the chosen step in the middle of the tree.
  void _scrollTo(int column) {
    if (_scrolled) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      final target =
          _left(column) + _boxWidth / 2 - position.viewportDimension / 2;
      _scroll.jumpTo(target.clamp(0, position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(kitProgressProvider(widget.kitId));
    final reviews = ref.watch(swatchReviewsProvider(widget.kitId));
    if (progress.steps.isEmpty) {
      return const Center(
        child: Text(
          'Pas encore d’étape : découpez la notice dans l’onglet Étapes.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    final known = {for (final s in progress.steps) s.step.id};
    final chosen = [
      _chosen,
      widget.initialStepId,
      progress.current?.step.id,
      progress.ordered.first.step.id,
    ].firstWhere((id) => id != null && known.contains(id))!;
    final layout = PlanningLayout(progress.order);
    _scrollTo(layout.columnOf[chosen]!);
    final inUse =
        {for (final s in progress.steps) ...progress.swatchesOn(s.step.id)}
            .where(reviews.containsKey)
            .toList()
          ..sort(
            (a, b) =>
                reviews[a]!.swatch.number.compareTo(reviews[b]!.swatch.number),
          );
    if (!inUse.contains(_swatchId)) _swatchId = null;
    final swatchId = _swatchId;

    void openSession(int id) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ColourSessionScreen(kitId: widget.kitId, swatchId: id),
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ColourFilter(
                    swatches: [for (final id in inUse) reviews[id]!],
                    selected: swatchId,
                    onSelected: (id) => setState(() {
                      _swatchId = id;
                      _onColour = id != null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Scrollbar(
                      controller: _scroll,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        child: SingleChildScrollView(
                          controller: _scroll,
                          scrollDirection: Axis.horizontal,
                          // Room for the orange ring of the chosen step.
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                          child: _Tree(
                            progress: progress,
                            layout: layout,
                            reviews: reviews,
                            chosen: chosen,
                            filter: swatchId,
                            onChoose: (id) => setState(() {
                              _chosen = id;
                              _onColour = false;
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _Legend(),
                  if (!progress.order.isManualOrder) ...[
                    const SizedBox(height: 16),
                    _OwnOrder(kitId: widget.kitId, progress: progress),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 24),
        SizedBox(
          width: 340,
          child: swatchId != null && _onColour
              ? _ColourPanel(
                  progress: progress,
                  review: reviews[swatchId]!,
                  onSession: () => openSession(swatchId),
                  onClear: () => setState(() => _swatchId = null),
                )
              : _StepPanel(
                  kitId: widget.kitId,
                  progress: progress,
                  reviews: reviews,
                  stepId: chosen,
                  onOpenStep: widget.onOpenStep,
                  onSession: openSession,
                  filtered: swatchId == null ? null : reviews[swatchId],
                  onBackToColour: () => setState(() => _onColour = true),
                ),
        ),
      ],
    );
  }
}

/// The steps in boxes, the chains and the arrows to the step taking each
/// sub-assembly up.
class _Tree extends StatelessWidget {
  const _Tree({
    required this.progress,
    required this.layout,
    required this.reviews,
    required this.chosen,
    required this.onChoose,
    this.filter,
  });

  final KitProgress progress;
  final PlanningLayout layout;
  final Map<int, SwatchReview> reviews;
  final int chosen;
  final ValueChanged<int> onChoose;

  /// Colour filtered: steps without it are dimmed.
  final int? filter;

  @override
  Widget build(BuildContext context) {
    final tree = progress.tree;
    final current = progress.current?.step.id;
    Offset at(int stepId) =>
        Offset(_left(layout.columnOf[stepId]!), _topOf(layout.rowOf[stepId]!));

    final chains = <(Offset, Offset)>[
      for (final s in progress.steps)
        if (tree.previousOf(s.step.id) case final previous?)
          (
            at(previous) + const Offset(_boxWidth, _boxHeight / 2),
            at(s.step.id) + const Offset(0, _boxHeight / 2),
          ),
    ];
    final arrows = <(Offset, Offset)>[
      for (final sub in tree.subassemblies)
        // One arrow per step taking it up (four wheels, front and rear).
        for (final taker in sub.takers)
          (
            at(sub.end) + const Offset(_boxWidth, _boxHeight / 2),
            at(taker) + const Offset(_boxWidth / 2, _boxHeight),
          ),
    ];

    return SizedBox(
      width: _left(layout.columnCount) + 8,
      height: _topOf(layout.rowCount) - _rowPitch + _boxHeight + 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _LinesPainter(chains, arrows)),
          ),
          for (final sub in tree.subassemblies)
            Positioned(
              left: _left(
                sub.steps
                    .map((id) => layout.columnOf[id]!)
                    .reduce((a, b) => a < b ? a : b),
              ),
              top: _topOf(layout.rowOfSub[sub]!) - 22,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Sous-ensemble ${_span(progress, sub)}'),
                    if (progress.order.movedAfter(sub) != null)
                      const TextSpan(
                        text: ' avancé',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          if (current != null)
            Positioned(
              left: at(current).dx,
              top: at(current).dy - _top,
              width: _boxWidth,
              child: const Text(
                'en cours',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          for (final s in progress.steps)
            Positioned(
              left: at(s.step.id).dx,
              top: at(s.step.id).dy,
              child: _StepBox(
                dimmed:
                    filter != null &&
                    !progress.swatchesOn(s.step.id).contains(filter),
                number: s.step.number,
                done: s.step.isDone,
                current: s.step.id == current,
                chosen: s.step.id == chosen,
                colours: [
                  for (final id in progress.swatchesOn(s.step.id)) ?reviews[id],
                ]..sort((a, b) => a.swatch.number.compareTo(b.swatch.number)),
                onTap: () => onChoose(s.step.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter(this.chains, this.arrows);

  /// From the step gone on from to the next, on one row.
  final List<(Offset, Offset)> chains;

  /// From the end of a sub-assembly to the bottom of the step taking it
  /// up: along its row, then up.
  final List<(Offset, Offset)> arrows;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.5;
    for (final (from, to) in chains) {
      canvas.drawLine(from, to, line);
    }
    final ink = Paint()
      ..color = AppColors.text
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (final (from, to) in arrows) {
      final corner = Offset(to.dx, from.dy);
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(to.dx, to.dy + 2),
        ink,
      );
      canvas.drawPath(
        Path()
          ..moveTo(to.dx - 5, to.dy + 8)
          ..lineTo(to.dx, to.dy + 2)
          ..lineTo(to.dx + 5, to.dy + 8),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.chains != chains || old.arrows != arrows;
}

/// A step: its manual number, small dots of its colours, its state; the
/// chosen one ringed in orange.
class _StepBox extends StatelessWidget {
  const _StepBox({
    this.dimmed = false,
    required this.number,
    required this.done,
    required this.current,
    required this.chosen,
    required this.colours,
    this.onTap,
  });

  final int number;
  final bool done;
  final bool current;
  final bool chosen;
  final List<SwatchReview> colours;
  final VoidCallback? onTap;

  /// Without the colour filtered.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    // Three dots fit in the box; more: two and « +N ».
    final shown = colours.take(colours.length > 3 ? 2 : 3).toList();
    final more = colours.length - shown.length;
    final state = done
        ? 'terminée'
        : current
        ? 'en cours'
        : 'à faire';
    return Semantics(
      button: onTap != null,
      selected: chosen,
      label: 'Étape $number, $state',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.3 : 1,
          child: Container(
            width: _boxWidth,
            height: _boxHeight,
            padding: const EdgeInsets.fromLTRB(0, 6, 0, 8),
            decoration: BoxDecoration(
              color: done ? AppColors.background : AppColors.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: current
                    ? AppColors.text
                    : done
                    ? AppColors.borderLight
                    : AppColors.border,
                width: current ? 2 : 1,
              ),
              boxShadow: chosen
                  ? const [
                      BoxShadow(color: AppColors.background, spreadRadius: 3),
                      BoxShadow(color: AppColors.accent, spreadRadius: 6),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  done ? '✓ $number' : '$number',
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: done ? AppColors.textSecondary : AppColors.text,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final c in shown)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.color == null
                              ? AppColors.surface
                              : Color(c.color!),
                          border: Border.all(
                            color: AppColors.border,
                            width: 0.5,
                          ),
                        ),
                      ),
                    if (more > 0)
                      Text(
                        '+$more',
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget sample(Widget box, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: _boxWidth / 2 + 8,
          height: _boxHeight / 2 + 8,
          child: FittedBox(
            child: Padding(padding: const EdgeInsets.all(8), child: box),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 12),
      ],
    );
    _StepBox box({
      bool done = false,
      bool current = false,
      bool chosen = false,
    }) => _StepBox(
      number: 4,
      done: done,
      current: current,
      chosen: chosen,
      colours: const [],
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        sample(box(done: true), 'terminée'),
        sample(box(current: true), 'en cours'),
        sample(box(), 'à faire'),
        sample(box(chosen: true), 'choisie'),
        const Text(
          '↑ rattaché à l’étape qui reprend le sous-ensemble',
          style: TextStyle(fontSize: 13),
        ),
      ],
    );
  }
}

/// « Ton ordre de montage », when it is not the manual's.
class _OwnOrder extends ConsumerWidget {
  const _OwnOrder({required this.kitId, required this.progress});

  final int kitId;
  final KitProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TON ORDRE DE MONTAGE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              UnderlineButton(
                label: 'Revenir à l’ordre de la notice',
                onPressed: () async {
                  final repository = ref.read(stepRepositoryProvider);
                  final places = await repository.resetMountOrder(kitId);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showNotice(
                    'Ordre de la notice rétabli',
                    onUndo: () => repository.restoreMountOrder(places),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final s in progress.ordered)
                Text(
                  s.step.isDone ? '✓${s.step.number}' : '${s.step.number}',
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: s.step.isDone
                        ? AppColors.textSecondary
                        : AppColors.text,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The chosen step: where it sits in the tree, its colours, the same
/// colours elsewhere, the place of its sub-assembly, « Marquer terminée ».
class _StepPanel extends ConsumerWidget {
  const _StepPanel({
    required this.kitId,
    required this.progress,
    required this.reviews,
    required this.stepId,
    required this.onOpenStep,
    required this.onSession,
    this.filtered,
    this.onBackToColour,
  });

  final int kitId;
  final KitProgress progress;
  final Map<int, SwatchReview> reviews;
  final int stepId;
  final void Function(int stepId) onOpenStep;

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
            '${_span(progress, sub)} · ${_takenText(progress, sub)}'
      else
        'Ligne principale',
      for (final taken in tree.takenUpAt(stepId))
        'Reprend le sous-ensemble ${_span(progress, taken)}',
    ];
    final state = step.isDone
        ? 'Terminée'
        : stepId == current
        ? 'En cours'
        : 'À faire';
    final before = progress.unfinishedBefore(stepId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'ÉTAPE CHOISIE',
                    style: secondary.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Étape $number · $state',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  for (final line in where) Text(line, style: secondary),
                  const SizedBox(height: 16),
                  ..._colours(context),
                  ..._sameColours(),
                  if (sub != null) _place(context, ref, sub),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!step.isDone) ...[
              Text(
                before.isEmpty
                    ? 'Possible dans n’importe quel ordre.'
                    : 'Possible dans n’importe quel ordre. '
                          '${frenchList([for (final s in before) '${s.step.number}'])} '
                          '${before.length == 1 ? 'n’est pas faite' : 'ne sont pas faites'} : '
                          'l’appli proposera de les valider aussi.',
                style: secondary,
              ),
              const SizedBox(height: 8),
              SwatchButton(
                onPressed: () => finishStep(context, ref, progress, stepId),
                label: 'Marquer terminée',
              ),
            ] else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: UnderlineButton(
                  onPressed: () =>
                      ref.read(stepRepositoryProvider).setDone(stepId, false),
                  icon: Icons.check_circle,
                  label: 'Terminée · rouvrir l’étape',
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: UnderlineButton(
                onPressed: () => onOpenStep(stepId),
                label: 'Ouvrir l’étape $number',
              ),
            ),
          ],
        ),
      ),
    );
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
                number: reviews[key.$1]?.swatch.number ?? 0,
                color: reviews[key.$1]?.color,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _colourName(reviews[key.$1]),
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

  static String _colourName(SwatchReview? review) {
    if (review == null) return '?';
    final paint = review.paint;
    return paint == null
        ? review.swatch.manualCode
        : '${review.swatch.manualCode} ${paint.paint.name}';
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
    final span = _span(progress, sub);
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

/// « Couleur » : one dot per colour used; a touch filters the tree on it,
/// a second touch takes the filter off.
class _ColourFilter extends StatelessWidget {
  const _ColourFilter({
    required this.swatches,
    required this.selected,
    required this.onSelected,
  });

  final List<SwatchReview> swatches;
  final int? selected;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    if (swatches.isEmpty) return const SizedBox();
    return Row(
      children: [
        const Text(
          'Couleur',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final r in swatches)
                  Semantics(
                    button: true,
                    selected: r.swatch.id == selected,
                    label: 'Couleur ${r.swatch.number}, ${r.swatch.manualCode}',
                    excludeSemantics: true,
                    child: Tooltip(
                      message: r.swatch.manualCode,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => onSelected(
                          r.swatch.id == selected ? null : r.swatch.id,
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: r.swatch.id == selected
                                  ? AppColors.text
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: SwatchDot(
                            number: r.swatch.number,
                            color: r.color,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The colour filtered: its steps, what paints together, the session.
class _ColourPanel extends StatelessWidget {
  const _ColourPanel({
    required this.progress,
    required this.review,
    required this.onSession,
    required this.onClear,
  });

  final KitProgress progress;
  final SwatchReview review;
  final VoidCallback onSession;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    final session = ColourSession(progress, review.swatch.id);
    final code = review.swatch.manualCode;
    final steps = [
      for (final s in progress.stepsUsing(review.swatch.id)) '${s.step.number}',
    ];
    final ready = [
      for (final c in session.colours)
        if (session.groupOf(c) == SessionGroup.ready) c,
    ];
    final after = [
      for (final c in session.colours)
        if (session.groupOf(c) == SessionGroup.after) c,
    ];
    final available = after.where(session.canTick).length;
    final done = session.colours.where((c) => c.isPainted).length;
    final marks = session.marks.length;
    String parts(int n) => n == 1 ? '1 pièce' : '$n pièces';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  Text(
                    'COULEUR FILTRÉE',
                    style: secondary.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SwatchDot(
                        number: review.swatch.number,
                        color: review.color,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _StepPanel._colourName(review),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    steps.length == 1
                        ? 'Étape ${steps.single}'
                        : 'Étapes ${steps.join(', ')}',
                    style: secondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ready.isEmpty
                        ? 'Rien à peindre avant montage.'
                        : 'Se peignent ensemble, avant montage : '
                              '${frenchList([for (final c in ready) '${c.partLabel} (étape ${progress.numberOf(c.stepId)})'])}.',
                  ),
                  if (after.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Après montage : ${parts(after.length)}, '
                      '${available == after.length
                          ? after.length == 1
                                ? 'disponible'
                                : 'toutes disponibles'
                          : available == 0
                          ? 'aucune disponible pour l’instant'
                          : '$available disponible${available > 1 ? 's' : ''}'}.',
                    ),
                  ],
                  if (marks > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      marks == 1
                          ? '1 marque sans pièce, sans case.'
                          : '$marks marques sans pièce, sans case.',
                      style: secondary,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text('Déjà peint : ${parts(done)}.', style: secondary),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: UnderlineButton(
                onPressed: onClear,
                label: 'Retirer le filtre',
              ),
            ),
            const SizedBox(height: 8),
            SwatchButton(onPressed: onSession, label: 'Ouvrir la séance $code'),
          ],
        ),
      ),
    );
  }
}
