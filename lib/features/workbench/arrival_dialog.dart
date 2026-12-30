import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/nuancier_buttons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../../core/database/app_database.dart' show BuildStep;
import '../placements/placement_repository.dart';
import '../steps/step_links.dart';
import 'kit_progress.dart';
import '../variants/variant_data.dart' show SwatchLabel;

/// Screen 6: arriving on a step whose colours are not all ticked painted.
/// For each one, "Elle est peinte" (forgot to tick) or "À peindre" (forgot
/// to paint). Returns the placements to tick as painted; null if closed.
Future<Set<int>?> showArrivalDialog(
  BuildContext context, {
  required int stepNumber,
  required List<PlacedSwatch> unpainted,
  required KitProgress progress,
  required Map<int, SwatchReview> reviews,
  required int kitId,
  BuildStep? step,
}) {
  return showDialog<Set<int>>(
    context: context,
    builder: (_) => _ArrivalDialog(
      stepNumber: stepNumber,
      unpainted: unpainted,
      progress: progress,
      reviews: reviews,
      kitId: kitId,
      step: step,
    ),
  );
}

class _ArrivalDialog extends ConsumerStatefulWidget {
  const _ArrivalDialog({
    required this.stepNumber,
    required this.unpainted,
    required this.progress,
    required this.reviews,
    required this.kitId,
    required this.step,
  });

  final int stepNumber;

  /// The step arrived at, for its reminders (ergonomics lot 7).
  final int kitId;
  final BuildStep? step;
  final List<PlacedSwatch> unpainted;
  final KitProgress progress;
  final Map<int, SwatchReview> reviews;

  @override
  ConsumerState<_ArrivalDialog> createState() => _ArrivalDialogState();
}

class _ArrivalDialogState extends ConsumerState<_ArrivalDialog> {
  /// Answer per colour: true "Elle est peinte", false "À peindre".
  final _answers = <int, bool>{};

  @override
  Widget build(BuildContext context) {
    final count = widget.unpainted.length;
    // Sub-assemblies taken up, step starting apart (ergonomics lot 7).
    final links = ref.watch(stepLinksProvider(widget.kitId)).value ?? const [];
    final reminders = switch (widget.step) {
      final step? => stepReminders(
        step: step,
        links: links,
        numberOfStep: {
          for (final s in widget.progress.steps) s.step.id: s.step.number,
        },
      ),
      null => const <String>[],
    };
    return AlertDialog(
      icon: const Icon(
        Icons.format_paint_outlined,
        color: AppColors.toCheckText,
      ),
      title: Column(
        children: [
          Text(
            'Avant de commencer l’étape ${widget.stepNumber}',
            style: const TextStyle(fontSize: 14, color: AppColors.toCheckText),
          ),
          const SizedBox(height: 4),
          Text(
            count == 1
                ? '1 couleur n’est pas marquée peinte'
                : '$count couleurs ne sont pas marquées peintes',
          ),
        ],
      ),
      content: SizedBox(
        width: 640,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final reminder in reminders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StepReminder(reminder),
              ),
            const Text(
              'Oubli de cocher, ou pièce à peindre avant l’assemblage ?',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            // Flexible: the reminders above eat into the dialog's height, so
            // the list shrinks (and scrolls) instead of overflowing.
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final placed in widget.unpainted) _row(placed),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        const Text(
          'Les couleurs « à peindre » restent dans À faire maintenant.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 8),
        SwatchButton(
          onPressed: () => Navigator.pop(context, {
            for (final MapEntry(:key, :value) in _answers.entries)
              if (value) key,
          }),
          label: 'Continuer',
        ),
      ],
    );
  }

  Widget _row(PlacedSwatch placed) {
    final id = placed.id;
    final review = widget.reviews[placed.swatchId];
    final after = widget.progress.paintAfterOf(placed);
    final rank = after != null
        ? 'après l’étape ${widget.progress.numberOf(after)}'
        : widget.progress.colourRank(placed);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          SwatchDot(number: review?.swatch.label ?? '?', color: review?.color),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: placed.partLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' · ${review?.swatch.manualCode ?? ''}'),
                  if (rank != null)
                    TextSpan(
                      text: '  ($rank)',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                ],
              ),
              style: const TextStyle(fontSize: 16),
            ),
          ),
          PillButton(
            label: 'Elle est peinte',
            selected: _answers[id] == true,
            onTap: () => setState(() => _answers[id] = true),
          ),
          const SizedBox(width: 8),
          PillButton(
            label: 'À peindre',
            selected: _answers[id] == false,
            onTap: () => setState(() => _answers[id] = false),
          ),
        ],
      ),
    );
  }
}

/// A reminder of the step (ergonomics lot 7): « Reprend l'étape 8 : avoir
/// le sous-ensemble prêt ». Ink outline, nothing to tick.
class StepReminder extends StatelessWidget {
  const StepReminder(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.text, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.call_merge, size: 20, color: AppColors.text),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
