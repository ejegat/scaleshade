/// The planning, first tab of the workbench (ergonomics lots 8 and 10):
/// the colour filter, the assembly tree in a band dragged sideways, the
/// panel of the step chosen (or of the colour filtered) and « À prévoir ».
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../steps/marking_steps.dart';
import '../steps/step_repository.dart';
import 'ahead_panel.dart';
import 'colour_session.dart';
import 'decal_sessions.dart';
import 'kit_progress.dart';
import 'planning_layout.dart';
import 'workbench_providers.dart';
import 'planning_text.dart';
import 'planning_tree.dart';
import 'planning_filter.dart';
import 'planning_step_panel.dart';
import 'planning_colour_panel.dart';
import 'planning_marking.dart';
import 'session_plan.dart';
import 'session_progress.dart';
import '../variants/variant_data.dart' show compareSwatches;

/// Width of the fade on the right edge of the band.
const _fadeWidth = 48.0;

/// The band shows the main line and one sub-assembly row (about 180 px,
/// seen on the Shelby: more left the panels too small); further rows
/// scroll up and down inside it, with a fade at the bottom.
const _maxRowsShown = 2;

/// An icon of the band's legend.
InlineSpan _legendIcon(IconData icon) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: Icon(icon, size: 13, color: AppColors.textSecondary),
);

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
    required this.sessions,
    required this.onOpenSession,
  });

  /// The plan by sessions (lot 17b): each box says its own.
  final SessionProgress sessions;
  final ValueChanged<AssemblySession> onOpenSession;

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
  PlanningOnly? _only;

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
      final left = treeLeft(column) + treePadding;
      final right = left + treeBoxWidth;
      final width = position.viewportDimension;
      double? target;
      if (centre) {
        target = left + treeBoxWidth / 2 - width / 2;
      } else if (left - treePadding < position.pixels) {
        target = left - treePadding;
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
    if (withDecals.isEmpty && _only == PlanningOnly.decals) _only = null;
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
            (a, b) => compareSwatches(reviews[a]!.swatch, reviews[b]!.swatch),
          );
    if (!inUse.contains(_swatchId)) _swatchId = null;
    final swatchId = _swatchId;
    final counts = {for (final c in progress.perSwatch) c.swatch.id: c};
    final ordered = orderedPaints(ref, widget.kitId);

    void openSession(int id) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ColourSessionScreen(kitId: widget.kitId, swatchId: id),
      ),
    );

    final left = chosenMarking != null && !(swatchId != null && _onColour)
        ? PlanningMarkingPanel(
            kitId: widget.kitId,
            marking: chosenMarking,
            session: sessions
                .where((s) => s.contains(chosenMarking.step.id))
                .firstOrNull,
            numberOf: progress.numberOf,
            onOpenStep: widget.onOpenStep,
          )
        : swatchId != null && _onColour
        ? PlanningColourPanel(
            progress: progress,
            review: reviews[swatchId]!,
            onSession: () => openSession(swatchId),
            onClear: () => setState(() => _swatchId = null),
          )
        : PlanningStepPanel(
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
            planned: switch (widget.sessions.sessionOfStep(chosen)) {
              final s? => (
                title: widget.sessions.title(s),
                onOpen: () => widget.onOpenSession(s),
              ),
              null => null,
            },
          );
    final right = AheadPanel(
      kitId: widget.kitId,
      onSession: openSession,
      onOpenStep: widget.onOpenStep,
      onShowAssembly: () => setState(() => _showOnly(PlanningOnly.assembly)),
      onShowBlocked: () => setState(() => _showOnly(PlanningOnly.blocked)),
    );
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    const gap = SizedBox(
      width: NuancierMetrics.gapL,
      height: NuancierMetrics.gapL,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanningFilter(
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

  /// « Assemblage seul », « Bloquées » or none: the colour filter goes.
  void _showOnly(PlanningOnly? only) {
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
    final height = treeHeight(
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
                    PlanningOnly.assembly => 'Assemblage seul : ${paintFreeText(progress)}',
                    PlanningOnly.blocked => 'Bloquées : ${blockedText(progress)}',
                    PlanningOnly.decals => 'Décalques : ${decalsText(progress, withDecals)}',
                    null => 'Glisser pour parcourir les ${progress.steps.length} étapes',
                  }} ${layout.rowCount > _maxRowsShown ? '↔ ↕' : '↔'}',
                  style: secondary,
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (_only == PlanningOnly.decals) ...[
                          _legendIcon(Icons.diamond_outlined),
                          const TextSpan(
                            text: ' décalques · MF = marquage final · ',
                          ),
                        ] else if (_only != PlanningOnly.blocked) ...[
                          _legendIcon(assemblyIcon),
                          TextSpan(
                            text: _only == PlanningOnly.assembly
                                ? ' sans peinture · prêt = prêt à monter · '
                                : ' sans peinture · ',
                          ),
                        ],
                        if (_only == null || _only == PlanningOnly.blocked) ...[
                          _legendIcon(Icons.close),
                          const TextSpan(text: ' manque · '),
                          _legendIcon(Icons.local_shipping_outlined),
                          const TextSpan(text: ' commandée · '),
                        ],
                        TextSpan(
                          text: _only == null
                              ? 'M2 = montage 2 · contour orange = choisie · '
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
                        padding: const EdgeInsets.all(treePadding),
                        child: PlanningTree(
                          progress: progress,
                          layout: layout,
                          reviews: reviews,
                          chosen: chosen,
                          filter: swatchId,
                          only: _only,
                          ordered: ordered,
                          markings: markings,
                          withDecals: withDecals,
                          sessionOf: (id) =>
                              switch (widget.sessions.sessionOfStep(id)) {
                                final s? => 'M${s.number}',
                                null => null,
                              },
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
