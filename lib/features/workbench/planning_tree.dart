/// The assembly tree of the planning: one box per step in assembly order,
/// the sub-assemblies under the main line, the final markings after the last
/// column. Its sizes are read by the band of `planning_view.dart`.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../palette/palette_review.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/assembly_tree.dart';
import '../steps/marking_steps.dart';
import '../steps/step_repository.dart';
import 'ahead_panel.dart';
import 'kit_progress.dart';
import 'planning_layout.dart';
import 'planning_text.dart';
import '../variants/variant_data.dart' show compareSwatches;

/// Size of a step's box and spacing of the tree.
const treeBoxWidth = 52.0;
const _boxHeight = 52.0;
const _columnPitch = 61.0;

/// From one row of the tree to the next: the box and the sub-assembly's
/// label above it (lot 10: tighter, the band is about 180 px high).
const _rowPitch = 74.0;

/// Room above the main line, for « en cours ».
const _top = 20.0;

/// Padding of the tree in the band: room for the orange ring of the
/// chosen step.
const treePadding = 8.0;

double treeLeft(int column) => column * _columnPitch;
double _topOf(int row) => _top + row * _rowPitch;

/// Height of a tree of [rows] rows, padding included.
double treeHeight(int rows) =>
    _topOf(rows) - _rowPitch + _boxHeight + 8 + 2 * treePadding;

/// The steps only filter: « Assemblage seul » (lot 11), « Bloquées »
/// (lot 12), « Décalques » (brick 10c-2).
enum PlanningOnly { assembly, blocked, decals }

/// The steps in boxes, the chains and the arrows to the step taking each
/// sub-assembly up.
class PlanningTree extends StatelessWidget {
  const PlanningTree({
    super.key,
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
    this.sessionOf,
  });

  /// « M2 »: the assembly session of a step still in the plan (lot 17b).
  final String? Function(int stepId)? sessionOf;

  final KitProgress progress;
  final PlanningLayout layout;
  final Map<int, SwatchReview> reviews;
  final int chosen;
  final ValueChanged<int> onChoose;

  /// Colour filtered: steps without it are dimmed.
  final int? filter;

  /// « Assemblage seul » or « Bloquées »: the other steps are dimmed.
  final PlanningOnly? only;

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
    return treeLeft(taker) + treeBoxWidth / 2 - 6 - treeLeft(first);
  }

  /// « Sous-ensemble 6–8 → repris à l'étape 9 » when it fits, else
  /// « 6–8 → 9 » (the legend of the band explains it).
  String _subLabel(Subassembly sub, int first) {
    final span = subassemblySpan(progress, sub);
    final long = 'Sous-ensemble $span → ${takenText(progress, sub)}';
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
    Offset at(int stepId) => Offset(
      treeLeft(layout.columnOf[stepId]!),
      _topOf(layout.rowOf[stepId]!),
    );

    final chains = <(Offset, Offset)>[
      for (final s in progress.steps)
        if (tree.previousOf(s.step.id) case final previous?)
          (
            at(previous) + const Offset(treeBoxWidth, _boxHeight / 2),
            at(s.step.id) + const Offset(0, _boxHeight / 2),
          ),
    ];
    final arrows = <(Offset, Offset)>[
      for (final sub in tree.subassemblies)
        // One arrow per step taking it up (four wheels, front and rear).
        for (final taker in sub.takers)
          (
            at(sub.end) + const Offset(treeBoxWidth, _boxHeight / 2),
            at(taker) + const Offset(treeBoxWidth / 2, _boxHeight),
          ),
    ];

    return SizedBox(
      width: treeLeft(layout.columnCount + markings.length) + 8,
      height: _topOf(layout.rowCount) - _rowPitch + _boxHeight + 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _LinesPainter(chains, arrows)),
          ),
          for (final sub in tree.subassemblies)
            Positioned(
              left: treeLeft(firstColumn(sub)),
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
              width: treeBoxWidth,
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
                      PlanningOnly.assembly => !progress.paintFree(s.step.id),
                      PlanningOnly.blocked =>
                        progress.blockedBy(s.step.id).isEmpty,
                      PlanningOnly.decals => !withDecals.contains(s.step.id),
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
                session: s.step.isDone ? null : sessionOf?.call(s.step.id),
                done: s.step.isDone,
                current: s.step.id == current,
                chosen: s.step.id == chosen,
                colours: [
                  for (final id in progress.swatchesOn(s.step.id)) ?reviews[id],
                ]..sort((a, b) => compareSwatches(a.swatch, b.swatch)),
                onTap: () => onChoose(s.step.id),
              ),
            ),
          for (final (i, m) in markings.indexed)
            Positioned(
              left: treeLeft(layout.columnCount + i),
              top: _topOf(0),
              child: _MarkingBox(
                key: Key('planning-marking-${m.step.id}'),
                scheme: m.step.scheme,
                done: m.step.isDone,
                chosen: m.step.id == chosen,
                decals: withDecals.contains(m.step.id),
                dimmed: switch (only) {
                  PlanningOnly.decals => !withDecals.contains(m.step.id),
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
    this.session,
    required this.number,
    required this.done,
    required this.current,
    required this.chosen,
    required this.colours,
    this.onTap,
  });

  /// Decals of its own: the small diamond in the top right corner.
  final bool decals;

  /// « M2 », under the colours with « prêt »; in the top left corner when
  /// the missing paint takes that line (a blocked step is never
  /// paint-free, so the corner is free).
  final String? session;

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
        if (session != null) 'séance ${session!.replaceFirst('M', 'Montage ')}',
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
              width: treeBoxWidth,
              height: _boxHeight,
              // « prêt » takes a third line: tighter, so that it fits
              // inside the 2 px ink frame of the step in progress.
              padding: ready || missing.isNotEmpty || session != null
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
                  if (session != null && missing.isNotEmpty)
                    Positioned(
                      left: 1,
                      top: -2,
                      child: Text(
                        session!,
                        style: const TextStyle(
                          fontSize: 8,
                          height: 1,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  if (decals)
                    const Positioned(right: 4, top: 1, child: DecalMark()),
                  // A box of fixed size: its text does not grow.
                  Positioned.fill(
                    child: MediaQuery.withNoTextScaling(
                      child: _content(shown, more),
                    ),
                  ),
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
        else if (ready || session != null)
          Text(
            [?session, if (ready) 'prêt'].join(' '),
            maxLines: 1,
            style: const TextStyle(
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
            width: treeBoxWidth,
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
                if (decals) const DecalMark(size: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The small ink diamond of a step with decals (the decal marker's shape).
class DecalMark extends StatelessWidget {
  const DecalMark({super.key, this.size = 9});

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
