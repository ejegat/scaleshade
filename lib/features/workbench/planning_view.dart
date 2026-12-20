/// The planning, first tab of the workbench (ergonomics lots 8 and 10):
/// the colour filter, the assembly tree in a band dragged sideways, the
/// panel of the step chosen (or of the colour filtered) and « À prévoir ».
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../shopping/purchase_list.dart';
import '../shopping/shopping_screen.dart' show openShoppingList;
import '../placements/decal_keypad.dart' show DecalDiamond;
import '../steps/assembly_tree.dart';
import '../steps/marking_steps.dart';
import '../steps/step_repository.dart';
import 'ahead_panel.dart';
import 'colour_session.dart';
import 'decal_session_screen.dart';
import 'decal_sessions.dart';
import 'finish_step.dart';
import 'kit_progress.dart';
import 'planning_layout.dart';
import 'workbench_providers.dart';
import '../../core/utils/paint_name.dart';

/// Size of a step's box and spacing of the tree.
const _boxWidth = 52.0;
const _boxHeight = 52.0;
const _columnPitch = 61.0;

/// From one row of the tree to the next: the box and the sub-assembly's
/// label above it (lot 10: tighter, the band is about 180 px high).
const _rowPitch = 74.0;

/// Room above the main line, for « en cours ».
const _top = 20.0;

/// Padding of the tree in the band: room for the orange ring of the
/// chosen step.
const _treePadding = 8.0;

/// Width of the fade on the right edge of the band.
const _fadeWidth = 48.0;

/// The band shows the main line and one sub-assembly row (about 180 px,
/// seen on the Shelby: more left the panels too small); further rows
/// scroll up and down inside it, with a fade at the bottom.
const _maxRowsShown = 2;

double _left(int column) => column * _columnPitch;
double _topOf(int row) => _top + row * _rowPitch;

/// Height of a tree of [rows] rows, padding included.
double _treeHeight(int rows) =>
    _topOf(rows) - _rowPitch + _boxHeight + 8 + 2 * _treePadding;

/// The steps only filter: « Assemblage seul » (lot 11), « Bloquées »
/// (lot 12), « Décalques » (brick 10c-2).
enum _Only { assembly, blocked, decals }

/// An icon of the band's legend.
InlineSpan _legendIcon(IconData icon) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: Icon(icon, size: 13, color: AppColors.textSecondary),
);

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

/// « 4 étapes et le marquage final »: what carries decals.
String _decalsText(KitProgress progress, Set<int> withDecals) {
  final steps = withDecals.where((id) => progress.stepOf(id) != null).length;
  return [
    if (steps > 0) steps == 1 ? '1 étape' : '$steps étapes',
    if (steps < withDecals.length) 'marquage final',
  ].join(' et ');
}

/// The colour filter, the tree band, then the chosen step's panel on the
/// left and « À prévoir » on the right (one under the other in portrait).
class PlanningView extends ConsumerStatefulWidget {
  const PlanningView({
    super.key,
    required this.kitId,
    required this.chosenStepId,
    required this.onChoose,
    required this.onOpenStep,
    this.onFinishKit,
  });

  final int kitId;

  /// Step chosen; null for the step in progress. Kept by the workbench, so
  /// coming back from a step chooses it.
  final int? chosenStepId;
  final ValueChanged<int> onChoose;

  /// « Ouvrir l'étape N ».
  final void Function(int stepId) onOpenStep;

  /// « Marquer la maquette terminée », once every step is finished; null
  /// otherwise.
  final VoidCallback? onFinishKit;

  @override
  ConsumerState<PlanningView> createState() => _PlanningViewState();
}

class _PlanningViewState extends ConsumerState<PlanningView> {
  /// Colour filter: steps using it stand out (lot 8b).
  int? _swatchId;

  /// « Assemblage seul » (lot 11) or « Bloquées » (lot 12): those steps
  /// stand out; one choice with the colours. Null: none.
  _Only? _only;

  /// The panel shows the filtered colour rather than the chosen step.
  bool _onColour = false;
  final _scroll = ScrollController();

  /// More steps on the right: the fade shows.
  final _more = ValueNotifier(false);

  /// Rows of sub-assemblies below the band: the bottom fade shows.
  final _vScroll = ScrollController();
  final _moreBelow = ValueNotifier(false);

  /// Step last brought into view; null before the first frame.
  int? _shown;

  /// « Étape en cours »: centre the step rather than just reveal it.
  bool _centreNext = false;

  @override
  void dispose() {
    _scroll.dispose();
    _more.dispose();
    _vScroll.dispose();
    _moreBelow.dispose();
    super.dispose();
  }

  void _updateMore() {
    if (_scroll.hasClients) {
      _more.value = _scroll.position.extentAfter > 1;
    }
    if (_vScroll.hasClients) {
      _moreBelow.value = _vScroll.position.extentAfter > 1;
    }
  }

  /// Brings the box of [column] into view after the frame: in the middle
  /// at opening or with [centre], otherwise only when it is outside.
  void _reveal(int column, {required bool centre, required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      final left = _left(column) + _treePadding;
      final right = left + _boxWidth;
      final width = position.viewportDimension;
      double? target;
      if (centre) {
        target = left + _boxWidth / 2 - width / 2;
      } else if (left - _treePadding < position.pixels) {
        target = left - _treePadding;
      } else if (right + _fadeWidth > position.pixels + width) {
        target = right + _fadeWidth - width;
      }
      if (target != null) {
        final to = target.clamp(0.0, position.maxScrollExtent);
        if (animate) {
          _scroll.animateTo(
            to,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          );
        } else {
          _scroll.jumpTo(to);
        }
      }
      _updateMore();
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
    final markings = markingsOfScheme(
      ref.watch(markingStepsProvider(widget.kitId)).value ?? const [],
      ref.watch(resolvedSchemeProvider(widget.kitId))?.scheme,
    );
    final sessions = ref.watch(decalSessionsProvider(widget.kitId));
    final withDecals = {for (final s in sessions) ...s.allStepIds};
    if (withDecals.isEmpty && _only == _Only.decals) _only = null;
    final known = {
      for (final s in progress.steps) s.step.id,
      for (final m in markings) m.step.id,
    };
    final current = progress.current?.step.id;
    final chosen = [
      widget.chosenStepId,
      current,
      progress.ordered.first.step.id,
    ].firstWhere((id) => id != null && known.contains(id))!;
    final layout = PlanningLayout(progress.order);
    // The final markings come after the tree, on its main line.
    int columnOf(int id) =>
        layout.columnOf[id] ??
        layout.columnCount + markings.indexWhere((m) => m.step.id == id);
    final chosenMarking = markings
        .where((m) => m.step.id == chosen)
        .firstOrNull;
    if (_shown != chosen) {
      _reveal(
        columnOf(chosen),
        centre: _shown == null || _centreNext,
        animate: _shown != null,
      );
      _shown = chosen;
      _centreNext = false;
    }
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
    final counts = {for (final c in progress.perSwatch) c.swatch.id: c};
    final ordered = _orderedOf(ref, widget.kitId);

    void openSession(int id) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ColourSessionScreen(kitId: widget.kitId, swatchId: id),
      ),
    );

    final left = chosenMarking != null && !(swatchId != null && _onColour)
        ? _MarkingPanel(
            kitId: widget.kitId,
            marking: chosenMarking,
            session: sessions
                .where((s) => s.contains(chosenMarking.step.id))
                .firstOrNull,
            numberOf: progress.numberOf,
            onOpenStep: widget.onOpenStep,
          )
        : swatchId != null && _onColour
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
            onFinishKit: widget.onFinishKit,
            onSession: openSession,
            filtered: swatchId == null ? null : reviews[swatchId],
            onBackToColour: () => setState(() => _onColour = true),
            session: sessions.where((s) => s.contains(chosen)).firstOrNull,
          );
    final right = AheadPanel(
      kitId: widget.kitId,
      onSession: openSession,
      onOpenStep: widget.onOpenStep,
      onShowAssembly: () => setState(() => _showOnly(_Only.assembly)),
      onShowBlocked: () => setState(() => _showOnly(_Only.blocked)),
    );
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    const gap = SizedBox(
      width: NuancierMetrics.gapL,
      height: NuancierMetrics.gapL,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ColourFilter(
          swatches: [for (final id in inUse) reviews[id]!],
          counts: counts,
          selected: swatchId,
          only: _only,
          withDecals: withDecals.isNotEmpty,
          onSelected: (id) => setState(() {
            _swatchId = id;
            _onColour = id != null;
            _only = null;
          }),
          onOnly: (only) =>
              setState(() => _showOnly(_only == only ? null : only)),
        ),
        const SizedBox(height: NuancierMetrics.gapM),
        _band(
          progress,
          layout,
          reviews,
          chosen,
          current,
          swatchId,
          ordered,
          markings,
          withDecals,
        ),
        const SizedBox(height: NuancierMetrics.gapM),
        Expanded(
          child: portrait
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: left),
                    gap,
                    Expanded(child: right),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: left),
                    gap,
                    Expanded(child: right),
                  ],
                ),
        ),
      ],
    );
  }

  /// A paint to buy of the kit's active scheme already in « Commandé »
  /// (« à la place » too, lot 12).
  static bool Function(int swatchId) _orderedOf(WidgetRef ref, int kitId) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final list = ref.watch(purchaseListProvider);
    return (swatchId) {
      final paint = scheme?.byId[swatchId]?.paint;
      return paint != null &&
          (list?.lineOfPaint(paint.paint.id)?.isOrdered ?? false);
    };
  }

  /// « Assemblage seul », « Bloquées » or none: the colour filter goes.
  void _showOnly(_Only? only) {
    _only = only;
    _swatchId = null;
    _onColour = false;
  }

  /// The tree in a white band of fixed height, dragged sideways with the
  /// finger (native scrolling, with momentum); the page itself does not
  /// scroll, so nothing else takes the drag.
  Widget _band(
    KitProgress progress,
    PlanningLayout layout,
    Map<int, SwatchReview> reviews,
    int chosen,
    int? current,
    int? swatchId,
    bool Function(int swatchId) ordered,
    List<StepWithZones> markings,
    Set<int> withDecals,
  ) {
    const secondary = TextStyle(fontSize: 12, color: AppColors.textSecondary);
    final height = _treeHeight(
      layout.rowCount < _maxRowsShown ? layout.rowCount : _maxRowsShown,
    );
    return Container(
      key: const Key('planning-band'),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.borderLight),
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
            child: Row(
              children: [
                Text(
                  '${switch (_only) {
                    _Only.assembly => 'Assemblage seul : ${paintFreeText(progress)}',
                    _Only.blocked => 'Bloquées : ${blockedText(progress)}',
                    _Only.decals => 'Décalques : ${_decalsText(progress, withDecals)}',
                    null => 'Glisser pour parcourir les ${progress.steps.length} étapes',
                  }} ${layout.rowCount > _maxRowsShown ? '↔ ↕' : '↔'}',
                  style: secondary,
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (_only == _Only.decals) ...[
                          _legendIcon(Icons.diamond_outlined),
                          const TextSpan(
                            text: ' décalques · MF = marquage final · ',
                          ),
                        ] else if (_only != _Only.blocked) ...[
                          _legendIcon(assemblyIcon),
                          TextSpan(
                            text: _only == _Only.assembly
                                ? ' sans peinture · prêt = prêt à monter · '
                                : ' sans peinture · ',
                          ),
                        ],
                        if (_only == null || _only == _Only.blocked) ...[
                          _legendIcon(Icons.close),
                          const TextSpan(text: ' manque · '),
                          _legendIcon(Icons.local_shipping_outlined),
                          const TextSpan(text: ' commandée · '),
                        ],
                        TextSpan(
                          text: _only == null
                              ? 'contour orange = choisie · '
                                    'tirets = sous-ensemble · '
                                    '6–8 → 9 : repris à l’étape 9'
                              : 'contour orange = choisie',
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: secondary,
                  ),
                ),
                if (!progress.order.isManualOrder) ...[
                  const Text('Ton ordre de montage ·', style: secondary),
                  const SizedBox(width: NuancierMetrics.gapS),
                  UnderlineButton(
                    label: 'Revenir à l’ordre de la notice',
                    onPressed: () async {
                      final repository = ref.read(stepRepositoryProvider);
                      final places = await repository.resetMountOrder(
                        widget.kitId,
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showNotice(
                        'Ordre de la notice rétabli',
                        onUndo: () => repository.restoreMountOrder(places),
                      );
                    },
                  ),
                ],
                if (current != null && current != chosen) ...[
                  const SizedBox(width: NuancierMetrics.gapL),
                  UnderlineButton(
                    label: 'Étape en cours',
                    icon: Icons.my_location,
                    onPressed: () {
                      _centreNext = true;
                      widget.onChoose(current);
                    },
                  ),
                ],
                // Keeps the row as high as when a button shows.
                const SizedBox(height: NuancierMetrics.minTouchTarget),
              ],
            ),
          ),
          SizedBox(
            height: height,
            child: Stack(
              children: [
                NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    _updateMore();
                    return false;
                  },
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _updateMore();
                      return false;
                    },
                    // Vertical only when the tree has more rows than the
                    // band shows.
                    child: SingleChildScrollView(
                      controller: _vScroll,
                      child: SingleChildScrollView(
                        key: const Key('planning-tree-scroll'),
                        controller: _scroll,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.all(_treePadding),
                        child: _Tree(
                          progress: progress,
                          layout: layout,
                          reviews: reviews,
                          chosen: chosen,
                          filter: swatchId,
                          only: _only,
                          ordered: ordered,
                          markings: markings,
                          withDecals: withDecals,
                          onChoose: (id) {
                            setState(() => _onColour = false);
                            widget.onChoose(id);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 28,
                  child: IgnorePointer(
                    child: ValueListenableBuilder(
                      valueListenable: _moreBelow,
                      builder: (context, more, _) => AnimatedOpacity(
                        opacity: more ? 1 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.surface.withValues(alpha: 0),
                                AppColors.surface,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  width: _fadeWidth,
                  child: IgnorePointer(
                    child: ValueListenableBuilder(
                      valueListenable: _more,
                      builder: (context, more, _) => AnimatedOpacity(
                        opacity: more ? 1 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.surface.withValues(alpha: 0),
                                AppColors.surface,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
    this.only,
    required this.ordered,
    this.markings = const [],
    this.withDecals = const {},
  });

  final KitProgress progress;
  final PlanningLayout layout;
  final Map<int, SwatchReview> reviews;
  final int chosen;
  final ValueChanged<int> onChoose;

  /// Colour filtered: steps without it are dimmed.
  final int? filter;

  /// « Assemblage seul » or « Bloquées »: the other steps are dimmed.
  final _Only? only;

  /// A paint to buy already ordered (« Commandé »).
  final bool Function(int swatchId) ordered;

  /// Final markings of the active scheme, after the last column (10c-2).
  final List<StepWithZones> markings;

  /// Steps (and markings) with decals of their own: a diamond in the box.
  final Set<int> withDecals;

  static const _labelStyle = TextStyle(
    fontSize: 11,
    color: AppColors.textSecondary,
  );

  /// A sub-assembly's label runs along its row up to the arrow of the first
  /// step taking it up, never across it.
  double _labelWidth(Subassembly sub, int first) {
    final taker = sub.takers
        .map((id) => layout.columnOf[id]!)
        .reduce((a, b) => a < b ? a : b);
    return _left(taker) + _boxWidth / 2 - 6 - _left(first);
  }

  /// « Sous-ensemble 6–8 → repris à l'étape 9 » when it fits, else
  /// « 6–8 → 9 » (the legend of the band explains it).
  String _subLabel(Subassembly sub, int first) {
    final span = _span(progress, sub);
    final long = 'Sous-ensemble $span → ${_takenText(progress, sub)}';
    final painter = TextPainter(
      text: TextSpan(text: long, style: _labelStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final fits = painter.width <= _labelWidth(sub, first);
    painter.dispose();
    if (fits) return long;
    final takers = [for (final t in sub.takers) '${progress.numberOf(t)}'];
    return '$span → ${takers.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final tree = progress.tree;
    final current = progress.current?.step.id;
    int firstColumn(Subassembly sub) => sub.steps
        .map((id) => layout.columnOf[id]!)
        .reduce((a, b) => a < b ? a : b);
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
      width: _left(layout.columnCount + markings.length) + 8,
      height: _topOf(layout.rowCount) - _rowPitch + _boxHeight + 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _LinesPainter(chains, arrows)),
          ),
          for (final sub in tree.subassemblies)
            Positioned(
              left: _left(firstColumn(sub)),
              top: _topOf(layout.rowOfSub[sub]!) - 17,
              width: _labelWidth(sub, firstColumn(sub)),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: _subLabel(sub, firstColumn(sub))),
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _labelStyle,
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
                // Steps of a sub-assembly: dashed boxes (lot 10).
                dashed: layout.rowOf[s.step.id]! > 0,
                dimmed:
                    (filter != null &&
                        !progress.swatchesOn(s.step.id).contains(filter)) ||
                    switch (only) {
                      _Only.assembly => !progress.paintFree(s.step.id),
                      _Only.blocked => progress.blockedBy(s.step.id).isEmpty,
                      _Only.decals => !withDecals.contains(s.step.id),
                      null => false,
                    },
                decals: withDecals.contains(s.step.id),
                paintFree: progress.paintFree(s.step.id),
                ready: progress.readyToMount(s.step.id),
                missing: [
                  for (final sw in progress.blockingSwatchesOf(s.step.id))
                    sw.manualCode,
                ],
                ordered: progress
                    .blockingSwatchesOf(s.step.id)
                    .every((sw) => ordered(sw.id)),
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
          for (final (i, m) in markings.indexed)
            Positioned(
              left: _left(layout.columnCount + i),
              top: _topOf(0),
              child: _MarkingBox(
                key: Key('planning-marking-${m.step.id}'),
                scheme: m.step.scheme,
                done: m.step.isDone,
                chosen: m.step.id == chosen,
                decals: withDecals.contains(m.step.id),
                dimmed: switch (only) {
                  _Only.decals => !withDecals.contains(m.step.id),
                  null => filter != null,
                  _ => true,
                },
                onTap: () => onChoose(m.step.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// A final marking in the tree: « MF », or « MF B » for one scheme;
/// a diamond when it has decals of its own.
class _MarkingBox extends StatelessWidget {
  const _MarkingBox({
    super.key,
    required this.scheme,
    required this.done,
    required this.chosen,
    required this.decals,
    required this.dimmed,
    required this.onTap,
  });

  final String? scheme;
  final bool done;
  final bool chosen;
  final bool decals;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = scheme == null ? 'MF' : 'MF $scheme';
    return Semantics(
      button: true,
      selected: chosen,
      label: '${markingName(scheme)}, ${done ? 'terminé' : 'à faire'}',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.3 : 1,
          child: Container(
            width: _boxWidth,
            height: _boxHeight,
            padding: const EdgeInsets.fromLTRB(2, 5, 2, 7),
            decoration: BoxDecoration(
              color: done ? AppColors.background : AppColors.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: done ? AppColors.borderLight : AppColors.border,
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
                  done ? '✓ $label' : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 14,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: done ? AppColors.textSecondary : AppColors.text,
                  ),
                ),
                if (decals) const _DecalMark(size: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The small ink diamond of a step with decals (the decal marker's shape).
class _DecalMark extends StatelessWidget {
  const _DecalMark({this.size = 9});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.785398,
      child: Container(
        width: size * 0.7,
        height: size * 0.7,
        color: AppColors.text,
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
    this.dashed = false,
    this.paintFree = false,
    this.ready = false,
    this.missing = const [],
    this.ordered = false,
    this.decals = false,
    required this.number,
    required this.done,
    required this.current,
    required this.chosen,
    required this.colours,
    this.onTap,
  });

  /// Decals of its own: the small diamond in the top right corner.
  final bool decals;

  final int number;
  final bool done;
  final bool current;
  final bool chosen;
  final List<SwatchReview> colours;
  final VoidCallback? onTap;

  /// Without the colour filtered.
  final bool dimmed;

  /// A step of a sub-assembly: dashed outline, unless it is in progress.
  final bool dashed;

  /// « Assemblage sans peinture » (lot 11): the assembly icon.
  final bool paintFree;

  /// « Prêt à monter » (lot 11): « prêt » under the colours (the full
  /// words do not fit the box; the band's legend says them).
  final bool ready;

  /// « Bloquée » (lot 12): codes of the paints to buy; « ✕ 99 », « ✕ 2 »
  /// beyond one, with the truck when they are all [ordered].
  final List<String> missing;
  final bool ordered;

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
      label: [
        'Étape $number, $state',
        if (paintFree) 'assemblage sans peinture',
        if (decals) 'décalques',
        if (ready) 'prêt à monter',
        if (missing.isNotEmpty)
          '${ordered ? 'commandée' : 'manque'} ${frenchList(missing)}',
      ].join(', '),
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.3 : 1,
          child: CustomPaint(
            foregroundPainter: dashed && !current
                ? _DashedOutline(
                    done ? AppColors.borderLight : AppColors.textSecondary,
                  )
                : null,
            child: Container(
              width: _boxWidth,
              height: _boxHeight,
              // « prêt » takes a third line: tighter, so that it fits
              // inside the 2 px ink frame of the step in progress.
              padding: ready || missing.isNotEmpty
                  ? const EdgeInsets.fromLTRB(0, 3, 0, 4)
                  : const EdgeInsets.fromLTRB(0, 5, 0, 7),
              decoration: BoxDecoration(
                color: done ? AppColors.background : AppColors.surface,
                borderRadius: BorderRadius.circular(4),
                border: dashed && !current
                    ? null
                    : Border.all(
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
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (paintFree)
                    const Positioned(
                      left: 3,
                      top: -2,
                      child: Icon(
                        assemblyIcon,
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (decals)
                    const Positioned(right: 4, top: 1, child: _DecalMark()),
                  Positioned.fill(child: _content(shown, more)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(List<SwatchReview> shown, int more) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          done ? '✓ $number' : '$number',
          style: TextStyle(
            fontFamily: AppFonts.title,
            fontSize: 16,
            height: 1.1,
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
                  color: c.color == null ? AppColors.surface : Color(c.color!),
                  border: Border.all(color: AppColors.border, width: 0.5),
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
        if (missing.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ordered ? Icons.local_shipping_outlined : Icons.close,
                size: 10,
                color: ordered ? AppColors.text : AppColors.missingText,
              ),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  missing.length == 1 ? missing.single : '${missing.length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1,
                    fontWeight: FontWeight.w600,
                    color: ordered ? AppColors.text : AppColors.missingText,
                  ),
                ),
              ),
            ],
          )
        else if (ready)
          const Text(
            'prêt',
            style: TextStyle(
              fontSize: 10,
              height: 1,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
      ],
    );
  }
}

/// Dashed outline of a sub-assembly's step box.
class _DashedOutline extends CustomPainter {
  const _DashedOutline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(NuancierMetrics.radius),
        ).deflate(0.5),
      );
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => old.color != color;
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
    this.onFinishKit,
    this.filtered,
    this.onBackToColour,
    this.session,
  });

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
    final ordered = _PlanningViewState._orderedOf(ref, kitId);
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
    ]..sort((a, b) => a.swatch.number.compareTo(b.swatch.number));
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
        : joinShown([
            review.swatch.manualCode,
            paintNameAfterCode(review.swatch.manualCode, paint.paint.name),
          ]);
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

/// « Couleur » : « Toutes », « Assemblage seul » (lot 11), « Bloquées »
/// (lot 12; one choice with the colours), then one swatch per colour used, with its code
/// and painted/total (the former « Peinture » card, lot 10). A touch
/// filters the tree on it, a second touch takes the filter off. The row
/// scrolls sideways when the colours do not fit.
class _ColourFilter extends StatelessWidget {
  const _ColourFilter({
    required this.swatches,
    required this.counts,
    required this.selected,
    required this.onSelected,
    required this.only,
    required this.onOnly,
    this.withDecals = false,
  });

  final List<SwatchReview> swatches;

  /// The kit has decals: the « Décalques » tab shows.
  final bool withDecals;

  /// Painted and placed colours, by swatch id (none for a colour only
  /// marked, without part).
  final Map<int, SwatchCount> counts;
  final int? selected;
  final ValueChanged<int?> onSelected;

  /// « Assemblage seul » (lot 11) and « Bloquées » (lot 12), right after
  /// « Toutes ».
  final _Only? only;
  final ValueChanged<_Only> onOnly;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final all = selected == null && only == null;

    /// An underlined tab, as « Toutes ».
    Widget tab({
      required bool on,
      required VoidCallback onTap,
      required String label,
      IconData? icon,
    }) => Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: NuancierMetrics.minTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: on ? style.ink : Colors.transparent,
                width: NuancierMetrics.underlineWidth,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: on ? style.ink : style.mutedText),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                  color: on ? style.ink : style.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Row(
      children: [
        Text(
          'Couleur',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: style.mutedText),
        ),
        const SizedBox(width: NuancierMetrics.gapM),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                tab(on: all, onTap: () => onSelected(null), label: 'Toutes'),
                const SizedBox(width: NuancierMetrics.gapS),
                tab(
                  on: only == _Only.assembly,
                  onTap: () => onOnly(_Only.assembly),
                  label: 'Assemblage seul',
                  icon: assemblyIcon,
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                tab(
                  on: only == _Only.blocked,
                  onTap: () => onOnly(_Only.blocked),
                  label: 'Bloquées',
                  icon: Icons.close,
                ),
                if (withDecals) ...[
                  const SizedBox(width: NuancierMetrics.gapS),
                  tab(
                    on: only == _Only.decals,
                    onTap: () => onOnly(_Only.decals),
                    label: 'Décalques',
                    icon: Icons.diamond_outlined,
                  ),
                ],
                Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.symmetric(
                    horizontal: NuancierMetrics.gapS,
                  ),
                  color: AppColors.borderLight,
                ),
                for (final r in swatches)
                  Padding(
                    padding: const EdgeInsets.only(right: NuancierMetrics.gapS),
                    child: _FilterSwatch(
                      review: r,
                      count: counts[r.swatch.id],
                      selected: r.swatch.id == selected,
                      onTap: () => onSelected(
                        r.swatch.id == selected ? null : r.swatch.id,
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

/// One colour of the filter: dot, code, painted/total; framed in ink
/// when chosen.
class _FilterSwatch extends StatelessWidget {
  const _FilterSwatch({
    required this.review,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final SwatchReview review;
  final SwatchCount? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final complete = count != null && count.painted == count.total;
    return Semantics(
      button: true,
      selected: selected,
      label:
          'Couleur ${review.swatch.number}, ${review.swatch.manualCode}'
          '${count == null ? '' : ', ${count.painted} sur ${count.total} peintes'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        child: Container(
          height: NuancierMetrics.minTouchTarget,
          padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(NuancierMetrics.radius),
            border: Border.all(
              color: selected ? AppColors.text : AppColors.borderLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwatchDot(
                number: review.swatch.number,
                color: review.color,
                size: 26,
              ),
              const SizedBox(width: 6),
              Text(
                review.swatch.manualCode,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '${count.painted}/${count.total}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              if (complete) ...[
                const SizedBox(width: 2),
                const Icon(Icons.check, size: 16, color: AppColors.inStockText),
              ],
            ],
          ),
        ),
      ),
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
        padding: const EdgeInsets.all(NuancierMetrics.gapL + 4),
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
            const SizedBox(height: NuancierMetrics.gapM),
            Wrap(
              spacing: NuancierMetrics.gapL,
              runSpacing: NuancierMetrics.gapS,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SwatchButton(
                  onPressed: onSession,
                  label: 'Ouvrir la séance $code',
                ),
                UnderlineButton(onPressed: onClear, label: 'Retirer le filtre'),
              ],
            ),
          ],
        ),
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
        const _DecalMark(size: 14),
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

/// A final marking chosen in the tree: its session in three moments
/// (gloss varnish, decals, matt varnish), the numbers to lay, and
/// « Ouvrir le marquage final ».
class _MarkingPanel extends ConsumerWidget {
  const _MarkingPanel({
    required this.kitId,
    required this.marking,
    required this.session,
    required this.numberOf,
    required this.onOpenStep,
  });

  final int kitId;
  final StepWithZones marking;
  final DecalSession? session;
  final int Function(int stepId) numberOf;
  final void Function(int stepId) onOpenStep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    final step = marking.step;
    final session = this.session;
    final decals = session?.decals ?? const [];
    final painted = session?.paintedInstead ?? 0;
    final steps = session?.stepIds ?? const <int>[];
    final buttons = <Widget>[
      if (session != null)
        UnderlineButton(
          onPressed: () => openDecalSession(context, kitId, step.id),
          label: 'Séance décalques',
        ),
      SwatchButton(
        onPressed: () => onOpenStep(step.id),
        icon: Icons.arrow_forward,
        label: 'Ouvrir le marquage final',
      ),
    ];
    Widget moment(int n, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text('$n. $text'),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NuancierMetrics.gapL + 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        markingName(step.scheme),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${step.isDone ? 'terminé' : 'à faire'} · '
                        'après tout le montage et toute la peinture',
                        style: secondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapM),
                Flexible(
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
            const SizedBox(height: NuancierMetrics.gapM),
            Expanded(
              child: ListView(
                children: [
                  if (session == null)
                    const Text(
                      'Aucun décalque à poser ici : ceux de cette page sont '
                      'posés avec leurs étapes.',
                      style: secondary,
                    )
                  else ...[
                    Text(
                      'Séance décalques · ${session.title(numberOf)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (steps.isNotEmpty)
                      Text(
                        'Regroupée avec la séance de '
                        '${steps.length == 1 ? 'l’étape' : 'les étapes'} '
                        '${frenchList([for (final id in steps) '${numberOf(id)}'])}.',
                        style: secondary,
                      ),
                    const SizedBox(height: NuancierMetrics.gapS),
                    moment(1, 'Vernis brillant'),
                    moment(
                      2,
                      '${decals.length == 1 ? '1 décalque' : '${decals.length} décalques'}'
                      ' · ${session.done} / ${session.total} posés'
                      '${painted == 0 ? '' : ' · ${painted == 1 ? '1 peint' : '$painted peints'} à la place'}',
                    ),
                    moment(3, 'Vernis mat'),
                    const SizedBox(height: NuancierMetrics.gapM),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final d in decals)
                          DecalDiamond(
                            number: d.number,
                            size: 34,
                            greyed: d.done,
                          ),
                      ],
                    ),
                    const SizedBox(height: NuancierMetrics.gapS),
                    const Text(
                      'En gris : posés (ou abîmés traités).',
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
}
