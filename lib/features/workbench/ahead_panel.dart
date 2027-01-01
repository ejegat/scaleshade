/// « À prévoir », right panel of the workbench planning (ergonomics lot 10):
/// the former « À faire maintenant », shorter. Missing colours on one line,
/// what to paint before the step in progress, what can be painted ahead,
/// and the steps to assemble without waiting (lot 11). Lot 12: the paints
/// to buy say which blocked steps they unblock.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ConsumableKind;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/palette_screen.dart';
import '../palette/scheme.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../shopping/purchase_list.dart';
import '../shopping/shopping_screen.dart' show openShoppingList;
import '../../core/widgets/labeled_switch.dart';
import '../kits/kit_repository.dart';
import 'decal_session_screen.dart';
import 'decal_sessions.dart';
import 'kit_progress.dart';
import 'workbench_providers.dart';
import '../variants/variant_data.dart' show SwatchLabel, compareSwatches;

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

/// « 3 étapes attendent un achat » (lot 12).
String blockedText(KitProgress progress) =>
    switch (progress.blockedSteps.length) {
      0 => 'aucune étape n’attend un achat',
      1 => '1 étape attend un achat',
      final n => '$n étapes attendent un achat',
    };

/// What a paint to buy unblocks (lot 12): « 99 débloque les étapes 1 et
/// 2 » for the first, « 302 (commandée) l'étape 2 » for the others.
String unblockText(
  String code,
  List<int> steps, {
  bool first = true,
  bool ordered = false,
}) {
  final where = steps.length == 1
      ? 'l’étape ${steps.single}'
      : 'les étapes ${frenchList([for (final s in steps) '$s'])}';
  return '$code${ordered ? ' (commandée)' : ''} '
      '${first ? 'débloque ' : ''}$where';
}

/// Paints shown in the « débloque » line; « et N autres » for the rest.
const unblocksShown = 3;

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
    required this.onShowBlocked,
  });

  final int kitId;

  /// Opens the session of a colour (lot 8).
  final void Function(int swatchId) onSession;

  /// « Ouvrir » of a step ready to mount (lot 11).
  final void Function(int stepId) onOpenStep;

  /// « Voir les N étapes sans peinture »: the « Assemblage seul » filter.
  final VoidCallback onShowAssembly;

  /// « et N autres » of the paints to buy: the « Bloquées » filter.
  final VoidCallback onShowBlocked;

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
      number: group.swatch.label,
      text: text,
      onSession: () => onSession(group.swatch.id),
    );

    return Card(
      child: ListView(
        padding: const EdgeInsets.all(NuancierMetrics.gapL + 4),
        children: [
          Text('À prévoir', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: NuancierMetrics.gapM),
          _Missing(
            kitId: kitId,
            progress: progress,
            onShowBlocked: onShowBlocked,
          ),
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
          DecalSessionList(kitId: kitId, progress: progress),
        ],
      ),
    );
  }

  /// « pour l'étape 4 », « après l'étape 9 ».
  static String _forSteps(String steps) =>
      steps.startsWith('après') ? steps : 'pour $steps';
}

/// « Séances décalques » (brick 10c-2, docs/specs_decalques.md §5): one
/// line per session (steps or final marking, title, decals laid) with
/// « Séance », and « Regrouper les décalques » (`Kits.groupDecalSessions`).
class DecalSessionList extends ConsumerWidget {
  const DecalSessionList({
    super.key,
    required this.kitId,
    required this.progress,
  });

  final int kitId;
  final KitProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(decalSessionsProvider(kitId));
    if (sessions.isEmpty) return const SizedBox();
    final missing = sessions.every((s) => s.finished)
        ? const <ConsumableKind>[]
        : ref.watch(missingDecalSuppliesProvider(kitId));
    final ordered = {
      for (final line in ref.watch(purchaseListProvider)?.ordered ?? const [])
        ?line.kind,
    };
    final group =
        ref
            .watch(kitsProvider)
            .value
            ?.where((k) => k.id == kitId)
            .firstOrNull
            ?.groupDecalSessions ??
        false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: NuancierMetrics.gapM),
        Row(
          children: [
            const Expanded(child: _Label('Séances décalques')),
            LabeledSwitch(
              key: const Key('group-decal-sessions'),
              label: 'Regrouper',
              value: group,
              onChanged: (value) => ref
                  .read(kitRepositoryProvider)
                  .setGroupDecalSessions(kitId, value),
            ),
          ],
        ),
        if (missing.isNotEmpty)
          Row(
            key: const Key('decal-supplies-missing'),
            children: [
              Icon(
                missing.every(ordered.contains)
                    ? Icons.local_shipping_outlined
                    : Icons.close,
                size: 18,
                color: AppColors.missingText,
              ),
              const SizedBox(width: NuancierMetrics.gapS),
              Expanded(
                child: Text(
                  'Il manque ${suppliesText(missing)}'
                  '${missing.every(ordered.contains) ? ' (commandé)' : ''}',
                  style: const TextStyle(color: AppColors.missingText),
                ),
              ),
              UnderlineButton(
                label: 'Liste d’achats',
                onPressed: () => openShoppingList(context),
              ),
            ],
          ),
        for (final s in sessions)
          SizedBox(
            height: 48,
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: s.title(progress.numberOf),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(
                          text: s.finished
                              ? ' · terminée'
                              : ' · ${s.done} / ${s.total} posés',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                UnderlineButton(
                  onPressed: () =>
                      openDecalSession(context, kitId, s.allStepIds.first),
                  label: 'Séance',
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The paints to buy for the steps blocked (lot 12), most steps unblocked
/// first, with a single « Liste d'achats »; codes without a catalogue
/// paint on a line of their own (to link, not to buy).
class _Missing extends ConsumerWidget {
  const _Missing({
    required this.kitId,
    required this.progress,
    required this.onShowBlocked,
  });

  final int kitId;
  final KitProgress progress;
  final VoidCallback onShowBlocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final list = ref.watch(purchaseListProvider);
    if (scheme == null) return const SizedBox();
    bool ordered(int swatchId) {
      final paint = scheme.byId[swatchId]?.paint;
      return paint != null &&
          (list?.lineOfPaint(paint.paint.id)?.isOrdered ?? false);
    }

    final unblocks = progress.unblocks;
    final shown = unblocks.take(unblocksShown).toList();
    final others = unblocks.length - shown.length;
    final unlinked = {
      for (final s in progress.reachableSteps)
        for (final id in progress.swatchesOn(s.step.id))
          if (scheme.byId[id] case final r? when r.isUnlinkedCode) r,
    }.toList()..sort((a, b) => compareSwatches(a.swatch, b.swatch));
    if (unblocks.isEmpty && unlinked.isEmpty) return const SizedBox();
    const figures = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

    return Container(
      margin: const EdgeInsets.only(bottom: NuancierMetrics.gapM),
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapM),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (unblocks.isNotEmpty)
            Row(
              children: [
                Icon(
                  shown.every((u) => ordered(u.swatch.id))
                      ? Icons.local_shipping_outlined
                      : Icons.close,
                  size: 18,
                  color: AppColors.missingText,
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        [
                          for (final (i, u) in shown.indexed)
                            unblockText(
                              u.swatch.manualCode,
                              u.steps,
                              first: i == 0,
                              ordered: ordered(u.swatch.id),
                            ),
                        ].join(' · '),
                        style: figures,
                      ),
                      if (others > 0) ...[
                        const SizedBox(width: NuancierMetrics.gapS),
                        UnderlineButton(
                          onPressed: onShowBlocked,
                          label: others == 1
                              ? 'et 1 autre'
                              : 'et $others autres',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                UnderlineButton(
                  onPressed: () => openShoppingList(context),
                  label: 'Liste d’achats',
                ),
              ],
            ),
          if (unlinked.isNotEmpty)
            Row(
              children: [
                const Icon(
                  Icons.link_off,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                Expanded(
                  child: Text(
                    '${unlinked.length == 1 ? 'Code sans peinture' : 'Codes sans peinture'} : '
                    '${unlinked.map((r) => r.swatch.manualCode).join(', ')} · '
                    'à lier au nuancier',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                UnderlineButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PaletteScreen(kitId: kitId),
                    ),
                  ),
                  label: 'Palette',
                ),
              ],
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
  final String number;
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
