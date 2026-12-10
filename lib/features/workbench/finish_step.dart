/// « Marquer terminée » for any step, in any order (ergonomics lot 8).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/step_repository.dart';
import 'kit_progress.dart';

/// What Eric answers when steps assembled before the one finished are not
/// finished.
enum FinishChoice { all, onlyThis }

/// Marks [stepId] finished. When steps assembled before it (those it goes
/// on from, sub-assemblies it takes up) are not finished, says so and
/// offers to finish them too: never blocks. Returns the ids marked
/// finished; null when Eric cancelled. [undo] shows « Annuler ».
Future<Set<int>?> finishStep(
  BuildContext context,
  WidgetRef ref,
  KitProgress progress,
  int stepId, {
  bool undo = true,
}) async {
  final before = progress.unfinishedBefore(stepId);
  var ids = {stepId};
  if (before.isNotEmpty) {
    final choice = await showDialog<FinishChoice>(
      context: context,
      builder: (_) => FinishStepDialog(
        stepNumber: progress.numberOf(stepId),
        before: [for (final s in before) s.step.number],
      ),
    );
    if (choice == null) return null;
    if (choice == FinishChoice.all) {
      ids = {for (final s in before) s.step.id, stepId};
    }
  }
  final repository = ref.read(stepRepositoryProvider);
  await repository.setStepsDone(ids, true);
  if (undo && context.mounted) {
    final numbers = [for (final id in ids) progress.numberOf(id)]..sort();
    ScaffoldMessenger.of(context).showNotice(
      numbers.length == 1
          ? 'Étape ${numbers.single} terminée'
          : 'Étapes ${frenchList([for (final n in numbers) '$n'])} terminées',
      onUndo: () => repository.setStepsDone(ids, false),
    );
  }
  return ids;
}

/// « L'étape 8 se monte sur les étapes 6 et 7, pas encore terminées. »
class FinishStepDialog extends StatelessWidget {
  const FinishStepDialog({
    super.key,
    required this.stepNumber,
    required this.before,
  });

  final int stepNumber;

  /// Numbers of the steps not finished, in Eric's order.
  final List<int> before;

  @override
  Widget build(BuildContext context) {
    final list = frenchList([for (final n in before) '$n']);
    final all = before.length <= 3
        ? 'Terminer ${frenchList([
            for (final n in [...before, stepNumber]) '$n',
          ])}'
        : 'Terminer les ${before.length + 1} étapes';
    return AlertDialog(
      title: Text('Terminer l’étape $stepNumber'),
      content: SizedBox(
        width: 480,
        child: Text(
          before.length == 1
              ? 'L’étape $stepNumber se monte sur l’étape $list, '
                    'pas encore terminée.'
              : 'L’étape $stepNumber se monte sur les étapes $list, '
                    'pas encore terminées.',
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        UnderlineButton(
          label: 'Seulement l’étape $stepNumber',
          onPressed: () => Navigator.pop(context, FinishChoice.onlyThis),
        ),
        SwatchButton(
          label: all,
          onPressed: () => Navigator.pop(context, FinishChoice.all),
        ),
      ],
    );
  }
}
