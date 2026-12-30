/// The panel of the colour filtered in the planning.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../placements/placement_summary.dart' show frenchList;
import 'colour_session.dart';
import 'kit_progress.dart';
import 'planning_text.dart';
import '../variants/variant_data.dart' show SwatchLabel;

/// The colour filtered: its steps, what paints together, the session.
class PlanningColourPanel extends StatelessWidget {
  const PlanningColourPanel({
    super.key,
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
                        number: review.swatch.label,
                        color: review.color,
                        size: 40,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          colourName(review),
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
