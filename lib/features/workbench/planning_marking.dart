part of 'planning_view.dart';

// Decals in the planning (brick 10c-2, lot 14): the final markings after
// the tree's last column, the diamond of a step with decals, a decal
// session's line and the panel of a final marking chosen.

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
