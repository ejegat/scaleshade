/// Painting session of one colour (ergonomics lot 8): every part of that
/// colour, all steps, in three groups; a touch ticks or unticks it.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ColourMark;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../kits/kit_repository.dart';
import '../palette/palette_review.dart';
import '../placements/placement_repository.dart';
import '../stock/pot_count.dart';
import 'kit_progress.dart';
import 'workbench_providers.dart';
import '../../core/utils/paint_name.dart';
import '../variants/variant_data.dart' show SwatchLabel;

/// Where a colour of the session stands.
enum SessionGroup {
  /// Painted before assembly, not ticked: any step, future ones too.
  ready,

  /// Painted after a step's assembly, not ticked: available once that step
  /// is finished, whatever the order.
  after,

  /// Ticked painted.
  done,
}

/// The colours of one swatch, grouped for a session. Computed, nothing
/// stored.
class ColourSession {
  ColourSession(this.progress, this.swatchId);

  final KitProgress progress;
  final int swatchId;

  /// Colours of the swatch, by step in Eric's order, then part.
  late final List<PlacedSwatch> colours = progress.coloursOf(swatchId)
    ..sort((a, b) {
      final byStep = progress.order
          .indexOf(progress.paintAfterOf(a) ?? a.stepId)
          .compareTo(
            progress.order.indexOf(progress.paintAfterOf(b) ?? b.stepId),
          );
      if (byStep != 0) return byStep;
      return comparePartReferences(a.partLabel, b.partLabel);
    });

  /// Marks of the swatch, nothing to tick.
  late final List<ColourMark> marks = progress.marksOfSwatch(swatchId)
    ..sort(
      (a, b) => progress.order
          .indexOf(a.stepId)
          .compareTo(progress.order.indexOf(b.stepId)),
    );

  SessionGroup groupOf(PlacedSwatch colour) => colour.isPainted
      ? SessionGroup.done
      : progress.paintAfterOf(colour) == null
      ? SessionGroup.ready
      : SessionGroup.after;

  /// A colour painted after a step can be ticked once that step is
  /// finished; a colour painted before, always.
  bool canTick(PlacedSwatch colour) => progress.isAvailable(colour);

  /// « étape 4 · en cours », « après l'étape 8 ».
  String stepText(PlacedSwatch colour) {
    final after = progress.paintAfterOf(colour);
    if (after != null) return 'après l’étape ${progress.numberOf(after)}';
    final current = progress.current?.step.id == colour.stepId;
    return 'étape ${progress.numberOf(colour.stepId)}'
        '${current ? ' · en cours' : ''}';
  }
}

/// The session screen: « Prêt à peindre », « Après montage », « Déjà
/// peint ». A colour ticked stays in its group until the session ends.
class ColourSessionScreen extends ConsumerStatefulWidget {
  const ColourSessionScreen({
    super.key,
    required this.kitId,
    required this.swatchId,
  });

  final int kitId;
  final int swatchId;

  @override
  ConsumerState<ColourSessionScreen> createState() =>
      _ColourSessionScreenState();
}

class _ColourSessionScreenState extends ConsumerState<ColourSessionScreen> {
  /// Group of each colour when first seen in the session: it stays there.
  final _groups = <int, SessionGroup>{};

  /// Colours ticked during the session (« cochée à l'instant »).
  final _ticked = <int>{};

  PlacementRepository get _placements => ref.read(placementRepositoryProvider);

  void _notice(String text, VoidCallback onUndo) =>
      ScaffoldMessenger.of(context).showNotice(text, onUndo: onUndo);

  Future<void> _toggle(PlacedSwatch colour, String code) async {
    final painted = !colour.isPainted;
    await _placements.setPainted([colour.id], painted);
    setState(() {
      if (painted) {
        _ticked.add(colour.id);
      } else {
        _ticked.remove(colour.id);
      }
    });
    if (!mounted) return;
    _notice(
      painted
          ? '${colour.partLabel} marquée peinte en $code'
          : '${colour.partLabel} n’est plus marquée peinte',
      () => _placements.setPainted([colour.id], !painted),
    );
  }

  Future<void> _tickAll(List<PlacedSwatch> colours, String code) async {
    final ids = [for (final c in colours) c.id];
    await _placements.setPainted(ids, true);
    setState(() => _ticked.addAll(ids));
    if (!mounted) return;
    _notice(
      ids.length == 1
          ? '1 pièce marquée peinte en $code'
          : '${ids.length} pièces marquées peintes en $code',
      () => _placements.setPainted(ids, false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final progress = ref.watch(kitProgressProvider(widget.kitId));
    final review = ref.watch(
      swatchReviewsProvider(widget.kitId),
    )[widget.swatchId];
    final session = ColourSession(progress, widget.swatchId);
    for (final c in session.colours) {
      _groups.putIfAbsent(c.id, () => session.groupOf(c));
    }
    List<PlacedSwatch> of(SessionGroup group) => [
      for (final c in session.colours)
        if (_groups[c.id] == group) c,
    ];
    final ready = of(SessionGroup.ready);
    final after = of(SessionGroup.after);
    final done = of(SessionGroup.done);
    final code = review?.swatch.manualCode ?? '';
    final marksBefore = [
      for (final m in session.marks)
        if (progress.markPaintAfterOf(m) == null) m,
    ];
    final marksAfter = [
      for (final m in session.marks)
        if (progress.markPaintAfterOf(m) != null) m,
    ];

    Widget chip(PlacedSwatch c) => _SessionChip(
      part: c.partLabel,
      detail: [
        session.stepText(c),
        if (c.toShare) 'à répartir',
        if (_ticked.contains(c.id) && c.isPainted) 'cochée à l’instant',
      ].join(' · '),
      painted: c.isPainted,
      onTap: session.canTick(c) ? () => _toggle(c, code) : null,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(kit?.name ?? '', code, review),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Card(
                        child: ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            _GroupTitle(
                              switch (ready.length) {
                                0 => 'PRÊT À PEINDRE · aucune pièce',
                                1 => 'PRÊT À PEINDRE · 1 pièce, toutes étapes',
                                final n =>
                                  'PRÊT À PEINDRE · $n pièces, toutes étapes',
                              },
                              trailing: ready.any((c) => !c.isPainted)
                                  ? UnderlineButton(
                                      label: 'Tout marquer peint',
                                      onPressed: () => _tickAll([
                                        for (final c in ready)
                                          if (!c.isPainted) c,
                                      ], code),
                                    )
                                  : null,
                            ),
                            _Chips([for (final c in ready) chip(c)]),
                            _Chips([
                              for (final (step, count) in _byStep(progress, [
                                for (final m in marksBefore) m.stepId,
                              ]))
                                _MarkLine(
                                  title:
                                      'Marque · étape '
                                      '${progress.numberOf(step)}',
                                  detail: count == 1
                                      ? 'sans pièce, sans case'
                                      : '$count marques sans pièce, sans case',
                                ),
                            ]),
                            if (ready.isEmpty && marksBefore.isEmpty)
                              const _Empty('Rien à peindre avant montage.'),
                            const SizedBox(height: 24),
                            _GroupTitle(
                              'APRÈS MONTAGE · '
                              '${after.length + marksAfter.length}',
                            ),
                            _Chips([for (final c in after) chip(c)]),
                            _Chips([
                              for (final (step, count) in _byStep(progress, [
                                for (final m in marksAfter)
                                  progress.markPaintAfterOf(m)!,
                              ]))
                                _markAfter(progress, step, count),
                            ]),
                            if (after.isEmpty && marksAfter.isEmpty)
                              const _Empty('Rien à peindre après montage.'),
                            const SizedBox(height: 24),
                            _GroupTitle('DÉJÀ PEINT · ${done.length}'),
                            _Chips([for (final c in done) chip(c)]),
                            if (done.isEmpty)
                              const _Empty('Aucune pièce peinte encore.'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(width: 340, child: _side(review)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Steps of [stepIds] in Eric's order, with how many times each comes.
  static List<(int, int)> _byStep(KitProgress progress, List<int> stepIds) {
    final counts = <int, int>{};
    for (final id in stepIds) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return [
      for (final id
          in counts.keys.toList()..sort(
            (a, b) =>
                progress.order.indexOf(a).compareTo(progress.order.indexOf(b)),
          ))
        (id, counts[id]!),
    ];
  }

  /// Marks painted after [after]: available once it is finished.
  Widget _markAfter(KitProgress progress, int after, int count) {
    final number = progress.numberOf(after);
    final available = progress.isDone(after);
    final marks = count == 1 ? 'marque' : '$count marques';
    return Opacity(
      opacity: available ? 1 : 0.5,
      child: _MarkLine(
        title: 'Sous-ensemble · après l’étape $number',
        detail: available
            ? 'disponible : étape $number terminée · $marks, sans case'
            : 'quand l’étape $number sera terminée · $marks, sans case',
      ),
    );
  }

  Widget _header(String kitName, String code, SwatchReview? review) {
    final paintName = review?.paint?.paint.name;
    final name = paintName == null ? '' : paintNameAfterCode(code, paintName);
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Retour au planning',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$kitName · Planning',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  joinShown(['Séance $code', name], ' · '),
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _side(SwatchReview? review) {
    const hint = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    final paint = review?.paint;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  if (review != null)
                    Row(
                      children: [
                        SwatchDot(
                          number: review.swatch.label,
                          color: review.color,
                          size: 48,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                paint == null
                                    ? review.swatch.manualCode
                                    : '${paint.label} · '
                                          '${review.status == SwatchStatus.missing ? 'à acheter' : stockText(paint.stock)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                joinShown([
                                  ?paint?.shownName,
                                  'couleur ${review.swatch.label} de la notice',
                                ], ' · '),
                                style: hint,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    'Un toucher coche ou décoche la pièce pour cette couleur.',
                    style: hint,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Les pièces cochées restent à leur place jusqu’à la fin '
                    'de la séance.',
                    style: hint,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'À l’établi, elles apparaîtront déjà peintes à leur '
                    'étape.',
                    style: hint,
                  ),
                ],
              ),
            ),
            SwatchButton(
              onPressed: () => Navigator.pop(context),
              label: 'Terminer la séance',
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 10, runSpacing: 10, children: children),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
  );
}

/// One part for this colour: ticked in green with a check, to paint in
/// white; greyed when its step is not finished (painted after it).
class _SessionChip extends StatelessWidget {
  const _SessionChip({
    required this.part,
    required this.detail,
    required this.painted,
    this.onTap,
  });

  final String part;
  final String detail;
  final bool painted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = painted ? AppColors.inStockText : AppColors.text;
    return Semantics(
      button: onTap != null,
      checked: painted,
      label: '$part, $detail',
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Material(
          color: painted ? AppColors.inStock : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: painted
                ? BorderSide.none
                : const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, minWidth: 96),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      painted ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 22,
                      color: foreground,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          part,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: foreground,
                          ),
                        ),
                        Text(
                          detail,
                          style: const TextStyle(
                            fontSize: 12,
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
        ),
      ),
    );
  }
}

/// A colour mark: nothing to tick (lot 6).
class _MarkLine extends StatelessWidget {
  const _MarkLine({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(
            detail,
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
