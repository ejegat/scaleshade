/// « À prévoir », right panel of the workbench planning (ergonomics lot 10):
/// the former « À faire maintenant », shorter. Missing colours on one line,
/// what to paint before the step in progress, what can be painted ahead,
/// and the steps to assemble without waiting (lot 11).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../shopping/purchase_list.dart';
import '../shopping/shopping_screen.dart' show openShoppingList;
import 'kit_progress.dart';
import 'workbench_providers.dart';

/// « Assemblage sans peinture » (ergonomics lot 11): the only icon of the
/// lot, on the tree's boxes, the filter, the step panel and « À monter
/// sans attendre » (two parts fitted together).
const assemblyIcon = Icons.extension;

/// Steps shown in « À monter sans attendre »; « Voir les N étapes sans
/// peinture » for the others.
const readyShown = 3;

/// « 7 étapes sans peinture avant montage, dont 2 prêtes à monter ».
String paintFreeText(KitProgress progress) {
  final free = progress.paintFreeSteps.length;
  final ready = progress.readyToMountSteps.length;
  if (free == 0) return 'aucune étape sans peinture avant montage';
  final steps = free == 1
      ? '1 étape sans peinture avant montage'
      : '$free étapes sans peinture avant montage';
  return switch (ready) {
    0 => '$steps, aucune prête à monter',
    1 => '$steps, dont 1 prête à monter',
    _ => '$steps, dont $ready prêtes à monter',
  };
}

/// Colours of the active scheme with nothing in stock, needed by the step
/// in progress or the next one: [colours] in swatch order, the [steps]
/// numbers needing them, and how many of them are [ordered] already.
typedef MissingColours = ({
  List<SwatchReview> colours,
  List<int> steps,
  int ordered,
});

/// Gathers the missing colours of the step in progress and the next one
/// in one line (lot 10) instead of one line per colour. [isOrdered] tells
/// a colour already ordered (shopping list).
MissingColours missingColours(
  KitProgress progress,
  ResolvedScheme scheme, {
  bool Function(SwatchReview review)? isOrdered,
}) {
  final colours = <int, SwatchReview>{};
  final steps = <int>{};
  for (final step in progress.currentAndNext) {
    for (final id in progress.swatchesOn(step.step.id)) {
      final review = scheme.byId[id];
      if (review == null || review.status != SwatchStatus.missing) continue;
      colours[id] = review;
      steps.add(step.step.number);
    }
  }
  final list = colours.values.toList()
    ..sort((a, b) => a.swatch.number.compareTo(b.swatch.number));
  return (
    colours: list,
    steps: steps.toList()..sort(),
    ordered: isOrdered == null ? 0 : list.where(isOrdered).length,
  );
}

/// « 3 couleurs manquent pour les étapes 1 et 2 ».
String missingText(MissingColours missing) {
  final n = missing.colours.length;
  final steps = missing.steps;
  final where = steps.length == 1
      ? 'l’étape ${steps.single}'
      : 'les étapes ${frenchList([for (final s in steps) '$s'])}';
  return n == 1
      ? '1 couleur manque pour $where'
      : '$n couleurs manquent pour $where';
}

/// Colours to paint now, each with « Séance »: before the step in
/// progress when something blocks it, and ahead (later steps, the same
/// colours while the pot is open).
class AheadPanel extends ConsumerWidget {
  const AheadPanel({
    super.key,
    required this.kitId,
    required this.onSession,
    required this.onOpenStep,
    required this.onShowAssembly,
  });

  final int kitId;

  /// Opens the session of a colour (lot 8).
  final void Function(int swatchId) onSession;

  /// « Ouvrir » of a step ready to mount (lot 11).
  final void Function(int stepId) onOpenStep;

  /// « Voir les N étapes sans peinture »: the « Assemblage seul » filter.
  final VoidCallback onShowAssembly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(kitProgressProvider(kitId));
    final reviews = ref.watch(swatchReviewsProvider(kitId));
    final current = progress.current;
    final blocking = progress.blocking;
    final ahead = blocking.isEmpty ? progress.upcoming() : progress.meanwhile;
    // The step in progress has its own line (« vous pouvez l'assembler »).
    final ready = [
      for (final s in progress.readyToMountSteps)
        if (s.step.id != current?.step.id) s,
    ];
    final paintFree = progress.paintFreeSteps.length;

    Widget row(ColourGroup group, String text) => _ColourRow(
      review: reviews[group.swatch.id],
      number: group.swatch.number,
      text: text,
      onSession: () => onSession(group.swatch.id),
    );

    return Card(
      child: ListView(
        padding: const EdgeInsets.all(NuancierMetrics.gapL + 4),
        children: [
          Text('À prévoir', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: NuancierMetrics.gapM),
          _Missing(kitId: kitId, progress: progress),
          if (current == null)
            const _Hint('Toutes les étapes sont terminées.')
          else if (blocking.isEmpty)
            _Hint(
              'Rien à peindre avant l’étape ${current.step.number} : '
              'vous pouvez l’assembler.',
            )
          else ...[
            _Label('À peindre avant l’étape ${current.step.number}'),
            for (final group in blocking)
              row(
                group,
                '${group.swatch.manualCode} · ${frenchList(group.parts)}',
              ),
          ],
          if (ahead.isNotEmpty) ...[
            const SizedBox(height: NuancierMetrics.gapM),
            const _Label('Pour prendre de l’avance'),
            for (final group in ahead)
              row(
                group,
                '${group.swatch.manualCode} · ${frenchList(group.parts)}, '
                '${_forSteps(progress.stepsText(group))}',
              ),
          ],
          if (ready.isNotEmpty) ...[
            const SizedBox(height: NuancierMetrics.gapM),
            const _Label('À monter sans attendre', icon: assemblyIcon),
            for (final s in ready.take(readyShown))
              _ReadyRow(
                progress: progress,
                stepId: s.step.id,
                onOpen: () => onOpenStep(s.step.id),
              ),
          ],
          if (paintFree > ready.take(readyShown).length)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: UnderlineButton(
                onPressed: onShowAssembly,
                label: paintFree == 1
                    ? 'Voir l’étape sans peinture'
                    : 'Voir les $paintFree étapes sans peinture',
              ),
            ),
        ],
      ),
    );
  }

  /// « pour l'étape 4 », « après l'étape 9 ».
  static String _forSteps(String steps) =>
      steps.startsWith('après') ? steps : 'pour $steps';
}

/// The missing colours on one line, with a single « Liste d'achats ».
class _Missing extends ConsumerWidget {
  const _Missing({required this.kitId, required this.progress});

  final int kitId;
  final KitProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final list = ref.watch(purchaseListProvider);
    if (scheme == null) return const SizedBox();
    final missing = missingColours(
      progress,
      scheme,
      isOrdered: (r) =>
          r.paint != null &&
          (list?.lineOfPaint(r.paint!.paint.id)?.isOrdered ?? false),
    );
    if (missing.colours.isEmpty) return const SizedBox();
    final codes = [for (final r in missing.colours) r.swatch.manualCode];
    final ordered = missing.ordered;
    return Container(
      margin: const EdgeInsets.only(bottom: NuancierMetrics.gapM),
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapM),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          const Icon(Icons.close, size: 18, color: AppColors.missingText),
          const SizedBox(width: NuancierMetrics.gapS),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: missingText(missing)),
                  TextSpan(
                    text:
                        ' (${codes.join(', ')})'
                        '${ordered == 0 ? '' : ' · ${ordered == 1 ? '1 commandée' : '$ordered commandées'}'}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: NuancierMetrics.gapS),
          UnderlineButton(
            onPressed: () => openShoppingList(context),
            label: 'Liste d’achats',
          ),
        ],
      ),
    );
  }
}

class _ColourRow extends StatelessWidget {
  const _ColourRow({
    required this.review,
    required this.number,
    required this.text,
    required this.onSession,
  });

  final SwatchReview? review;
  final int number;
  final String text;
  final VoidCallback onSession;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SwatchDot(number: number, color: review?.color, size: 24),
        const SizedBox(width: NuancierMetrics.gapS + 2),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        UnderlineButton(onPressed: onSession, label: 'Séance'),
      ],
    );
  }
}

/// « Étape 6 · sous-ensemble 6–8 · rien à peindre », « Ouvrir ».
class _ReadyRow extends StatelessWidget {
  const _ReadyRow({
    required this.progress,
    required this.stepId,
    required this.onOpen,
  });

  final KitProgress progress;
  final int stepId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final sub = progress.tree.subassemblyOf(stepId);
    final span = sub == null
        ? null
        : sub.steps.length == 1
        ? '${progress.numberOf(sub.start)}'
        : '${progress.numberOf(sub.start)}–${progress.numberOf(sub.end)}';
    final detail = [
      if (span != null) 'sous-ensemble $span',
      progress.afterSwatchesOf(stepId).isEmpty
          ? 'rien à peindre'
          : 'couleurs après montage',
    ].join(' · ');
    return Row(
      children: [
        Text(
          'Étape ${progress.numberOf(stepId)}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: Text(
            detail,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapS),
        UnderlineButton(onPressed: onOpen, label: 'Ouvrir'),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapXs),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: NuancierMetrics.gapXs),
          ],
          Text(text, style: style),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: AppColors.textSecondary));
  }
}
