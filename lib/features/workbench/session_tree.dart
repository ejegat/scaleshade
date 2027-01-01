/// The tree by sessions (ergonomics lot 17b-2): a column per session, its
/// steps or colours in boxes, and the links between them. A touch on a box
/// brings out what it waits for and what it holds back.
library;

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../shopping/shopping_screen.dart' show openShoppingList;
import 'ahead_panel.dart' show assemblyIcon;
import 'colour_session.dart';
import 'planning_text.dart';
import 'session_graph.dart';
import 'session_panel.dart' show ColourSquare;
import 'session_plan.dart';
import 'session_progress.dart';
import 'workbench_providers.dart';

const _boxWidth = 172.0;

/// Between two columns: room for the links.
const _columnGap = 64.0;
const _rowGap = 12.0;
const _padding = 20.0;

double _columnLeft(int column) =>
    _padding + _columnGap / 2 + column * (_boxWidth + _columnGap);

class SessionTree extends ConsumerStatefulWidget {
  const SessionTree({
    super.key,
    required this.kitId,
    required this.sessions,
    required this.onOpenStep,
    required this.onOpenSession,
  });

  final int kitId;
  final SessionProgress sessions;
  final void Function(int stepId) onOpenStep;

  /// A column's title: its session in the « Séances » view.
  final ValueChanged<PlanSession> onOpenSession;

  @override
  ConsumerState<SessionTree> createState() => _SessionTreeState();
}

class _SessionTreeState extends ConsumerState<SessionTree> {
  /// The box touched; null for none, every link then discreet.
  SessionNode? _chosen;
  final _scroll = ScrollController();

  /// The session in progress was brought into view.
  bool _placed = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _showCurrent(int column) {
    _placed = true;
    if (column <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(
        (_columnLeft(column) - _columnGap).clamp(
          0,
          _scroll.position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!sessionsReady(ref, widget.kitId)) return const SizedBox();
    final sessions = widget.sessions;
    final graph = SessionGraph(sessions);
    if (graph.columns.isEmpty) {
      return const Center(child: Text('Tout est monté et peint.'));
    }
    if (!_placed) {
      _showCurrent(
        graph.columns.indexWhere((c) => c.session == sessions.current),
      );
    }
    final chosen = graph.columns
        .expand((c) => c.nodes)
        .where((n) => n == _chosen)
        .firstOrNull;
    final ordered = orderedPaints(ref, widget.kitId);

    // Two lines of text, larger with the text of the tablet.
    final boxHeight = 20 + MediaQuery.textScalerOf(context).scale(38);
    final rowPitch = boxHeight + _rowGap;
    final places = <SessionNode, Offset>{
      for (final (i, c) in graph.columns.indexed)
        for (final (j, n) in c.nodes.indexed)
          n: Offset(_columnLeft(i), _rowGap + j * rowPitch),
    };
    final rows = graph.columns.map((c) => c.nodes.length).reduce(max);
    final width = _columnLeft(graph.columns.length);
    final lit = {
      ?chosen,
      if (chosen != null) ...[...graph.before(chosen), ...graph.after(chosen)],
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                key: const Key('session-tree-scroll'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: max(width, constraints.maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _titles(graph),
                      const Divider(height: 1, color: AppColors.borderLight),
                      Expanded(
                        child: SingleChildScrollView(
                          child: SizedBox(
                            height: 2 * _rowGap + rows * rowPitch,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _LinksPainter(
                                      links: graph.links,
                                      places: places,
                                      boxHeight: boxHeight,
                                      chosen: chosen,
                                    ),
                                  ),
                                ),
                                for (final MapEntry(key: node, value: at)
                                    in places.entries)
                                  Positioned(
                                    left: at.dx,
                                    top: at.dy,
                                    width: _boxWidth,
                                    height: boxHeight,
                                    child: _box(
                                      node,
                                      chosen: node == chosen,
                                      dimmed:
                                          chosen != null && !lit.contains(node),
                                      ordered: ordered,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          _bar(graph, chosen),
        ],
      ),
    );
  }

  /// « Montage 2 », « en cours »: a touch opens the session.
  Widget _titles(SessionGraph graph) {
    final sessions = widget.sessions;
    return Padding(
      padding: const EdgeInsets.only(left: _padding + _columnGap / 2),
      child: Row(
        children: [
          for (final (:session, nodes: _) in graph.columns)
            Padding(
              padding: const EdgeInsets.only(right: _columnGap),
              child: SizedBox(
                width: _boxWidth,
                child: Semantics(
                  button: true,
                  child: InkWell(
                    key: Key(
                      'tree-${session is AssemblySession ? 'M' : 'P'}'
                      '${session.number}',
                    ),
                    onTap: () => widget.onOpenSession(session),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Row(
                        children: [
                          Icon(
                            session is AssemblySession
                                ? assemblyIcon
                                : Icons.brush_outlined,
                            size: 18,
                          ),
                          const SizedBox(width: NuancierMetrics.gapS),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sessions.title(session),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppFonts.title,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                if (session == sessions.current ||
                                    sessions.isFinished(session))
                                  Text(
                                    session == sessions.current
                                        ? 'en cours'
                                        : session is AssemblySession
                                        ? 'terminé'
                                        : 'terminée',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _box(
    SessionNode node, {
    required bool chosen,
    required bool dimmed,
    required bool Function(int swatchId) ordered,
  }) {
    final sessions = widget.sessions;
    final progress = sessions.progress;
    final String title, detail;
    final bool done;
    IconData? icon;
    var tone = AppColors.textSecondary;
    int? colour;
    switch (node) {
      case StepNode(:final stepId):
        final parts = {for (final p in progress.partsOf(stepId)) p.part.id};
        done = progress.isDone(stepId);
        title = 'Étape ${progress.numberOf(stepId)}';
        if (done) {
          detail = 'montée';
        } else if (progress.readyToMount(stepId)) {
          detail = 'prêt à monter';
          tone = AppColors.inStockText;
        } else {
          detail = parts.isEmpty
              ? ''
              : '${parts.length} pièce${parts.length > 1 ? 's' : ''}';
        }
      case ColourNode(:final swatchId, :final paints):
        final review = sessions.reviews[swatchId];
        colour = review?.color;
        done = paints.every(sessions.isPaintDone);
        title = colourName(review);
        if (done) {
          detail = 'peinte';
        } else if (review?.toBuy ?? false) {
          final onOrder = ordered(swatchId);
          detail = onOrder ? 'commandée' : 'à acheter';
          icon = onOrder ? Icons.local_shipping_outlined : Icons.close;
          tone = onOrder ? AppColors.text : AppColors.missingText;
        } else {
          detail = paintsText(paints);
        }
    }
    if (done) {
      icon = Icons.check;
      tone = AppColors.inStockText;
    }
    return Semantics(
      button: true,
      selected: chosen,
      label: [title, if (detail.isNotEmpty) detail].join(', '),
      excludeSemantics: true,
      // White under a dimmed box: no link shows through.
      child: ColoredBox(
        color: AppColors.surface,
        child: Opacity(
          opacity: dimmed ? 0.3 : 1,
          child: Material(
            color: done ? AppColors.background : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NuancierMetrics.radius),
              side: BorderSide(
                color: chosen ? AppColors.text : AppColors.border,
                width: chosen ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: () => setState(() => _chosen = chosen ? null : node),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    if (node is ColourNode) ...[
                      ColourSquare(colour, width: 20, height: 36),
                      const SizedBox(width: NuancierMetrics.gapS),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.25,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (detail.isNotEmpty)
                            Row(
                              children: [
                                if (icon != null) ...[
                                  Icon(icon, size: 14, color: tone),
                                  const SizedBox(width: NuancierMetrics.gapXs),
                                ],
                                Expanded(
                                  child: Text(
                                    detail,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.25,
                                      color: tone,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// What the box touched waits for and holds back, and its action.
  Widget _bar(SessionGraph graph, SessionNode? chosen) {
    final sessions = widget.sessions;
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(
        horizontal: _padding,
        vertical: NuancierMetrics.gapM,
      ),
      child: chosen == null
          ? const Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Touchez une case pour voir ce qu’elle attend et ce qu’elle '
                'débloque, ou un titre pour ouvrir la séance.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameOf(chosen),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        [
                          if (_left(graph.before(chosen)) case final before
                              when before.isNotEmpty)
                            'Attend ${_listOf(before)}'
                          else
                            'N’attend rien',
                          if (_left(graph.after(chosen)) case final after
                              when after.isNotEmpty)
                            'débloque ${_listOf(after)}',
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                switch (chosen) {
                  StepNode(:final stepId) => SwatchButton(
                    icon: Icons.arrow_forward,
                    label:
                        'Ouvrir l’étape ${sessions.progress.numberOf(stepId)}',
                    onPressed: () => widget.onOpenStep(stepId),
                  ),
                  ColourNode(:final swatchId, :final paints)
                      when (sessions.reviews[swatchId]?.toBuy ?? false) &&
                          !paints.every(sessions.isPaintDone) =>
                    SwatchButton(
                      icon: Icons.arrow_forward,
                      label: 'Voir la liste d’achats',
                      onPressed: () => openShoppingList(context),
                    ),
                  ColourNode(:final swatchId) => SwatchButton(
                    icon: Icons.arrow_forward,
                    label: 'Ouvrir la séance ${_codeOf(swatchId)}',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ColourSessionScreen(
                          kitId: widget.kitId,
                          swatchId: swatchId,
                        ),
                      ),
                    ),
                  ),
                },
              ],
            ),
    );
  }

  String _codeOf(int swatchId) =>
      widget.sessions.reviews[swatchId]?.swatch.manualCode ?? '?';

  String _nameOf(SessionNode node) => switch (node) {
    StepNode(:final stepId) =>
      'Étape ${widget.sessions.progress.numberOf(stepId)}',
    ColourNode(:final swatchId) => colourName(
      widget.sessions.reviews[swatchId],
    ),
  };

  /// The nodes of [nodes] not finished.
  List<SessionNode> _left(List<SessionNode> nodes) => [
    for (final n in nodes)
      if (switch (n) {
        StepNode(:final stepId) => !widget.sessions.progress.isDone(stepId),
        ColourNode(:final paints) => !paints.every(widget.sessions.isPaintDone),
      })
        n,
  ];

  /// « les étapes 10 et 16 », « 90, 7 et l'étape 3 ».
  String _listOf(List<SessionNode> nodes) {
    final steps = [
      for (final n in nodes.whereType<StepNode>())
        widget.sessions.progress.numberOf(n.stepId),
    ];
    return frenchList([
      for (final n in nodes.whereType<ColourNode>()) _codeOf(n.swatchId),
      if (steps.isNotEmpty) stepsText(steps, the: true),
    ]);
  }
}

/// The links between neighbouring sessions, discreet; once a box is touched,
/// all of its own in ink and no other.
class _LinksPainter extends CustomPainter {
  const _LinksPainter({
    required this.links,
    required this.places,
    required this.boxHeight,
    required this.chosen,
  });

  final List<SessionLink> links;
  final Map<SessionNode, Offset> places;
  final double boxHeight;
  final SessionNode? chosen;

  @override
  void paint(Canvas canvas, Size size) {
    final mine = <SessionLink>[], others = <SessionLink>[];
    for (final l in links) {
      (chosen != null && (l.from == chosen || l.to == chosen) ? mine : others)
          .add(l);
    }
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.border;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.text;
    // Those that jump over a session would only blur the tree: they show
    // when one of their boxes is touched.
    if (chosen == null) {
      for (final l in others) {
        final columns =
            (places[l.to]!.dx - places[l.from]!.dx) / (_boxWidth + _columnGap);
        if (columns < 1.5) _link(canvas, l, faint);
      }
    }
    for (final l in mine) {
      _link(canvas, l, ink);
    }
  }

  void _link(Canvas canvas, SessionLink link, Paint paint) {
    final from = places[link.from]!, to = places[link.to]!;
    final end = to + Offset(0, boxHeight / 2);
    final path = Path();
    if (from.dx == to.dx) {
      // Same session: round the left side.
      final start = from + Offset(0, boxHeight / 2);
      path
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx - 26, start.dy, end.dx - 26, end.dy, end.dx, end.dy);
    } else {
      final start = from + Offset(_boxWidth, boxHeight / 2);
      path
        ..moveTo(start.dx, start.dy)
        ..cubicTo(
          start.dx + _columnGap / 2,
          start.dy,
          end.dx - _columnGap / 2,
          end.dy,
          end.dx,
          end.dy,
        );
    }
    path
      ..moveTo(end.dx - 6, end.dy - 4)
      ..lineTo(end.dx, end.dy)
      ..lineTo(end.dx - 6, end.dy + 4);
    canvas.drawPath(path, paint);
  }

  /// Rebuilt with the plan: always drawn again.
  @override
  bool shouldRepaint(_LinksPainter oldDelegate) => true;
}
