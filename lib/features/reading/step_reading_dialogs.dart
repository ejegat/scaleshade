import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage;
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import 'marker_reader.dart';
import 'step_reading.dart';

/// Reads the step numbers of [pages] with a progress dialog and a cancel
/// button. Null when cancelled or failed (a message says why).
Future<StepReadingResult?> runStepReading(
  BuildContext context,
  WidgetRef ref,
  List<ManualPage> pages, {
  StepMarkerProfile profile = StepMarkerProfile.platz,
}) async {
  final service = await ref.read(stepReadingServiceProvider.future);
  if (!context.mounted) return null;
  return runReading(
    context,
    title: 'Lecture des numéros d’étape',
    pageCount: pages.length,
    fallback: 'Le découpage à la main reste possible.',
    read: (reader, onProgress, isCancelled) => service.read(
      pages,
      reader: reader,
      profile: profile,
      onProgress: onProgress,
      isCancelled: isCancelled,
    ),
  );
}

/// Runs a reading of [pageCount] pages behind a progress dialog with a
/// cancel button. Null when cancelled or failed: a message says why, then
/// [fallback] (what Eric can do by hand).
Future<T?> runReading<T>(
  BuildContext context, {
  required String title,
  required int pageCount,
  required String fallback,
  String unit = 'Page',
  required Future<T> Function(
    TextReader reader,
    void Function(int done) onProgress,
    bool Function() isCancelled,
  )
  read,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final progress = ValueNotifier(0);
  var cancelled = false;
  final reader = MlKitTextReader();

  final reading = read(
    reader,
    (done) => progress.value = done,
    () => cancelled,
  );
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: ValueListenableBuilder(
            valueListenable: progress,
            builder: (context, done, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$unit ${done < pageCount ? done + 1 : done} '
                  'sur $pageCount',
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: pageCount == 0 ? null : done / pageCount,
                  color: AppColors.text,
                  backgroundColor: AppColors.background,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tout se passe sur la tablette, sans connexion.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => cancelled = true,
            child: const Text('Annuler'),
          ),
        ],
      ),
    ),
  );

  try {
    return await reading;
  } on ReadingCancelled {
    messenger.showSnackBar(
      const SnackBar(content: Text('Lecture annulée : rien n’a changé.')),
    );
    return null;
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('La lecture n’a pas abouti ($e). $fallback')),
    );
    return null;
  } finally {
    await reader.close();
    navigator.pop();
    progress.dispose();
  }
}

/// What to do with a reading.
enum ReadingChoice { apply, preview }

/// Summary of a reading: steps found, numbers missing or left aside, and
/// what happens next. A kit already cut by hand only gets a preview.
Future<ReadingChoice?> showReadingSummary(
  BuildContext context,
  StepReadingResult result, {
  required bool hasOwnSteps,
  required int currentSteps,
}) {
  final plan = result.plan;
  final found = plan.steps.length;
  return showDialog<ReadingChoice>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        found == 0
            ? 'Aucun numéro d’étape trouvé'
            : '${found == 1 ? '1 étape trouvée' : '$found étapes trouvées'} '
                  'sur ${plural(result.pageIds.length, 'page')}',
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (found == 0)
              Text(
                result.framed
                    ? 'La lecture n’a reconnu aucune étape (cadres avec un '
                          'numéro détouré dans le coin, comme chez Revell). '
                          'Tracez les étapes à la main.'
                    : 'La lecture n’a reconnu aucun numéro d’étape (cases '
                          'noires avec un numéro blanc, comme chez Platz / '
                          'NuNu). Tracez les étapes à la main.',
              ),
            if (found > 0)
              Text(
                'Numéros lus : ${plan.steps.first.number} à '
                '${plan.steps.last.number}.',
              ),
            if (plan.missing.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Non trouvées : ${plan.missing.map((n) => 'étape $n').join(', ')}. '
                'Leur place reste dans la zone de l’étape précédente : '
                'coupez-la à la main.',
                style: const TextStyle(color: AppColors.toCheckText),
              ),
            ],
            if (plan.ignored.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${plan.ignored.length == 1 ? '1 numéro lu' : '${plan.ignored.length} numéros lus'} '
                'hors de l’ordre, mis de côté.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
            if (found > 0) ...[
              const SizedBox(height: 16),
              Text(
                hasOwnSteps
                    ? 'Votre découpage ($currentSteps étapes) n’est pas '
                          'modifié. L’aperçu montre les zones lues en '
                          'pointillé bleu, pour comparer.'
                    : currentSteps > 0
                    ? 'Les $currentSteps étapes proposées par une lecture '
                          'précédente seront remplacées.'
                    : 'Les zones proposées apparaissent en pointillé orange, '
                          '« à vérifier » : vous les corrigez comme les '
                          'autres.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
        if (found > 0)
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              hasOwnSteps ? ReadingChoice.preview : ReadingChoice.apply,
            ),
            child: Text(
              hasOwnSteps
                  ? 'Voir l’aperçu'
                  : 'Proposer ${plural(found, 'étape')}',
            ),
          ),
      ],
    ),
  );
}
