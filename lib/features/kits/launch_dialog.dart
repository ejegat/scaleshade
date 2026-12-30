import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../workbench/kit_progress.dart';
import '../workbench/workbench_providers.dart';
import '../variants/variant_data.dart' show SwatchLabel, compareSwatches;

/// "Lancer la maquette" (preparation, step 11): the missing colours of the
/// active scheme, each with the first step where it is used; they are on
/// the shopping list already (it is computed). It never blocks: a kit is built over
/// time and paints can be bought on the way. Returns true to launch.
Future<bool> showLaunchDialog(BuildContext context, int kitId) async {
  final launch = await showDialog<bool>(
    context: context,
    builder: (_) => _LaunchDialog(kitId: kitId),
  );
  return launch ?? false;
}

/// A missing colour and where it is first needed.
typedef _Missing = ({SwatchReview review, int? firstStep});

class _LaunchDialog extends ConsumerStatefulWidget {
  const _LaunchDialog({required this.kitId});

  final int kitId;

  @override
  ConsumerState<_LaunchDialog> createState() => _LaunchDialogState();
}

class _LaunchDialogState extends ConsumerState<_LaunchDialog> {
  static List<_Missing> _missing(ResolvedScheme scheme, KitProgress progress) {
    final list = [
      for (final r in scheme.missing)
        (review: r, firstStep: progress.firstStepOf(r.swatch.id)),
    ];
    // By first step; colours placed nowhere yet come last.
    list.sort((a, b) {
      final x = a.firstStep ?? 1 << 30;
      final y = b.firstStep ?? 1 << 30;
      return x != y
          ? x.compareTo(y)
          : compareSwatches(a.review.swatch, b.review.swatch);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ref.watch(resolvedSchemeProvider(widget.kitId));
    final progress = ref.watch(kitProgressProvider(widget.kitId));
    if (scheme == null) {
      return const AlertDialog(
        content: SizedBox(
          height: 80,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    final missing = _missing(scheme, progress);
    final schemeName = scheme.scheme == null
        ? ''
        : ' du schéma ${scheme.scheme}';

    return AlertDialog(
      title: const Text('Lancer la maquette'),
      content: SizedBox(
        width: 560,
        child: missing.isEmpty
            ? Text(
                scheme.reviews.isEmpty
                    ? 'La palette est vide : rien à vérifier dans le stock. '
                          'La maquette passera en cours.'
                    : 'Toutes les couleurs$schemeName sont en stock, ou un '
                          'équivalent. La maquette passera en cours.',
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${plural(missing.length, 'couleur')}$schemeName '
                    '${missing.length > 1 ? 'manquent' : 'manque'} dans le '
                    'stock. Elles sont dans la liste d’achats : vous pouvez '
                    'lancer quand même et les acheter en cours de route.',
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final m in missing) _MissingRow(missing: m),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context, false),
        ),
        SwatchButton(
          label: 'Lancer la maquette',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}

class _MissingRow extends StatelessWidget {
  const _MissingRow({required this.missing});

  final _Missing missing;

  @override
  Widget build(BuildContext context) {
    final review = missing.review;
    final paint = review.paint;
    final where = missing.firstStep == null
        ? 'pas encore posée'
        : 'sert dès l’étape ${missing.firstStep}';
    final note = paint == null
        ? 'pas dans le nuancier : à trouver vous-même'
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SwatchDot(number: review.swatch.label, color: review.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paint == null
                      ? review.swatch.manualCode
                      : '${review.swatch.manualCode} · ${paint.labelWithName}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  note == null ? where : '$where · $note',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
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
