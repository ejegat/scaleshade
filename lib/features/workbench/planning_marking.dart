/// The panel of a final marking chosen in the planning (brick 10c-2).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../placements/decal_keypad.dart' show DecalDiamond;
import '../steps/marking_steps.dart';
import '../steps/step_repository.dart';
import 'decal_session_screen.dart';
import 'decal_sessions.dart';

/// A final marking chosen in the tree: its session in three moments
/// (gloss varnish, decals, matt varnish), the numbers to lay, and
/// « Ouvrir le marquage final ».
class PlanningMarkingPanel extends ConsumerWidget {
  const PlanningMarkingPanel({
    super.key,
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
