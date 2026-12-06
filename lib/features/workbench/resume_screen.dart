import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show Kit, KitStatus, ShoppingOrigin;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/swatch_dot.dart';
import '../kits/kit_form_screen.dart';
import '../kits/kit_repository.dart';
import '../manual/manual_screen.dart';
import '../palette/palette_review.dart';
import '../palette/palette_repository.dart';
import '../palette/palette_screen.dart';
import '../palette/scheme.dart';
import '../shopping/shopping_repository.dart';
import '../shopping/shopping_screen.dart';
import '../placements/placement_repository.dart';
import '../placements/placement_summary.dart';
import 'kit_progress.dart';
import 'painted_parts_screen.dart';
import 'step_screen.dart';
import 'workbench_providers.dart';

/// Screen 5: where the kit stands (assembly and painting) and what to do
/// now. Opening a kit in progress lands here.
class ResumeScreen extends ConsumerWidget {
  const ResumeScreen({super.key, required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kits = ref.watch(kitsProvider);
    final kit = kits.value?.where((k) => k.id == kitId).firstOrNull;
    if (kits.hasValue && kit == null) {
      // The kit was deleted from its form: leave its screen too.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final route = ModalRoute.of(context);
        if (context.mounted && route != null && route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      });
      return const Scaffold();
    }
    if (kit == null) return const Scaffold();
    final progress = ref.watch(kitProgressProvider(kitId));
    final reviews = ref.watch(swatchReviewsProvider(kitId));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(kit: kit),
            Expanded(
              child: progress.steps.isEmpty
                  ? _NoSteps(kitId: kitId)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _AssemblyCard(kit: kit, progress: progress),
                                const SizedBox(height: 24),
                                Expanded(
                                  child: _PaintingCard(
                                    kitId: kitId,
                                    progress: progress,
                                    reviews: reviews,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 6,
                            child: _ToDoCard(
                              kit: kit,
                              progress: progress,
                              reviews: reviews,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.kit});

  final Kit kit;

  @override
  Widget build(BuildContext context) {
    final details = [
      kit.manufacturer,
      kit.scale,
      kit.status.label.toLowerCase(),
    ].where((s) => s.isNotEmpty).join(' · ');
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
            tooltip: 'Retour aux maquettes',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  details,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  kit.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => KitFormScreen(kit: kit),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Fiche'),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PaletteScreen(kitId: kit.id),
              ),
            ),
            icon: const Icon(Icons.palette_outlined),
            label: const Text('Palette'),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ManualScreen(kitId: kit.id),
              ),
            ),
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Préparation'),
          ),
        ],
      ),
    );
  }
}

/// Shown when the manual has no step yet.
class _NoSteps extends StatelessWidget {
  const _NoSteps({required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pas encore d’étapes : importez la notice et découpez ses étapes '
            'pour suivre l’assemblage.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ManualScreen(kitId: kitId),
              ),
            ),
            child: const Text('Ouvrir la notice'),
          ),
        ],
      ),
    );
  }
}

class _AssemblyCard extends ConsumerWidget {
  const _AssemblyCard({required this.kit, required this.progress});

  final Kit kit;
  final KitProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = progress.current;
    final total = progress.steps.length;
    final done = progress.doneCount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Assemblage',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                Text(
                  done == 1 ? '1 étape terminée' : '$done étapes terminées',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: current == null
                        ? 'Terminé'
                        : 'Étape ${current.step.number}',
                  ),
                  TextSpan(
                    text: current == null ? ' · $total étapes' : ' sur $total',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 36,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                minHeight: 8,
                color: AppColors.inStockText,
                backgroundColor: AppColors.background,
              ),
            ),
            const SizedBox(height: 16),
            if (current != null)
              FilledButton.icon(
                onPressed: () =>
                    openStep(context, ref, kit.id, current.step.id),
                icon: const Icon(Icons.arrow_forward),
                label: Text('Ouvrir l’étape ${current.step.number}'),
              )
            else if (kit.status != KitStatus.finished)
              FilledButton.icon(
                onPressed: () => ref
                    .read(kitRepositoryProvider)
                    .setStatus(kit.id, KitStatus.finished),
                icon: const Icon(Icons.emoji_events_outlined),
                label: const Text('Marquer la maquette terminée'),
              )
            else
              OutlinedButton(
                onPressed: () =>
                    openStep(context, ref, kit.id, progress.steps.last.step.id),
                child: const Text('Revoir les étapes'),
              ),
          ],
        ),
      ),
    );
  }
}

class _PaintingCard extends StatelessWidget {
  const _PaintingCard({
    required this.kitId,
    required this.progress,
    required this.reviews,
  });

  final int kitId;
  final KitProgress progress;
  final Map<int, SwatchReview> reviews;

  @override
  Widget build(BuildContext context) {
    final ahead = progress.partsPaintedAhead;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Peinture',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                if (ahead > 0)
                  Text(
                    ahead == 1
                        ? '1 pièce peinte en avance'
                        : '$ahead pièces peintes en avance',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${progress.paintedCount} '),
                  TextSpan(
                    text: progress.placedCount == 0
                        ? 'aucune couleur posée'
                        : 'couleurs peintes sur ${progress.placedCount}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 36,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in progress.perSwatch)
                      Container(
                        padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                        decoration: BoxDecoration(
                          color: c.painted == c.total
                              ? AppColors.inStock
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SwatchDot(
                              number: c.swatch.number,
                              color: reviews[c.swatch.id]?.color,
                              size: 28,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              c.swatch.manualCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${c.painted}/${c.total}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (c.painted == c.total) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.check,
                                size: 18,
                                color: AppColors.inStockText,
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PaintedPartsScreen(kitId: kitId),
                ),
              ),
              icon: const Icon(Icons.view_module_outlined),
              label: const Text('Pièces peintes et grappes'),
            ),
          ],
        ),
      ),
    );
  }
}

/// "À faire maintenant": blocking colours of the current step, then the
/// same colours on later steps while the pot is open.
class _ToDoCard extends ConsumerWidget {
  const _ToDoCard({
    required this.kit,
    required this.progress,
    required this.reviews,
  });

  final Kit kit;
  final KitProgress progress;
  final Map<int, SwatchReview> reviews;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = progress.current;
    final blocking = progress.blocking;
    final meanwhile = progress.meanwhile;

    void tick(ColourGroup group) => ref
        .read(placementRepositoryProvider)
        .setPainted([for (final p in group.placements) p.placement.id], true);

    return Card(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'À faire maintenant',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          _MissingColours(kitId: kit.id, progress: progress),
          if (current == null)
            const _Hint('Toutes les étapes sont terminées.')
          else if (blocking.isEmpty) ...[
            _Hint(
              'Rien à peindre avant l’étape ${current.step.number} : '
              'vous pouvez l’assembler.',
            ),
            if (progress.upcoming().isNotEmpty) ...[
              const SizedBox(height: 16),
              const _SectionLabel('Pour prendre de l’avance'),
              for (final group in progress.upcoming())
                _GroupRow(
                  group: group,
                  review: reviews[group.swatch.id],
                  text:
                      '${frenchList(group.parts)} en '
                      '${group.swatch.manualCode} pour '
                      '${progress.stepsText(group)}',
                  background: AppColors.background,
                  onTick: () => tick(group),
                ),
            ],
          ] else ...[
            _SectionLabel(
              'Bloquant pour l’étape ${current.step.number}',
              color: AppColors.missingText,
            ),
            for (final group in blocking)
              _GroupRow(
                group: group,
                review: reviews[group.swatch.id],
                text:
                    '${frenchList(group.parts)} à peindre en '
                    '${group.swatch.manualCode}',
                background: AppColors.missing,
                onTick: () => tick(group),
              ),
          ],
          if (meanwhile.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _SectionLabel('Pendant que la couleur est sortie'),
            for (final group in meanwhile)
              _GroupRow(
                group: group,
                review: reviews[group.swatch.id],
                text:
                    '${group.parts.length == 1 ? '1 autre pièce' : '${group.parts.length} autres pièces'} en '
                    '${group.swatch.manualCode} dans '
                    '${progress.stepsText(group)} : '
                    '${frenchList(group.parts)}',
                background: AppColors.background,
                onTick: () => tick(group),
              ),
          ],
        ],
      ),
    );
  }
}

/// Colours of the active scheme with nothing in stock, needed by the step
/// in progress or the next one, with the way to the shopping list.
class _MissingColours extends ConsumerWidget {
  const _MissingColours({required this.kitId, required this.progress});

  final int kitId;
  final KitProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final onList = ref.watch(shoppingPaintIdsProvider).value ?? const {};
    if (scheme == null) return const SizedBox();
    final rows = <({SwatchReview review, int step})>[];
    final seen = <int>{};
    for (final step in progress.currentAndNext) {
      for (final id in progress.swatchesOn(step.step.id)) {
        final review = scheme.byId[id];
        if (review == null || review.status != SwatchStatus.missing) continue;
        if (seen.add(id)) rows.add((review: review, step: step.step.number));
      }
    }
    if (rows.isEmpty) return const SizedBox();
    rows.sort(
      (a, b) => a.review.swatch.number.compareTo(b.review.swatch.number),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionLabel(
            'Couleurs manquantes',
            color: AppColors.missingText,
          ),
          for (final (:review, :step) in rows)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(
                color: AppColors.missing,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  SwatchDot(number: review.swatch.number, color: review.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${review.paint?.label ?? review.swatch.manualCode} '
                      'manque pour l’étape $step',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (review.paint case final paint?
                      when !onList.contains(paint.paint.id))
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(
                          kMinTouchTarget,
                          kMinTouchTarget,
                        ),
                        backgroundColor: AppColors.surface,
                      ),
                      onPressed: () => ref
                          .read(shoppingRepositoryProvider)
                          .addAll(
                            [paint.paint.id],
                            ShoppingOrigin.review,
                            kitId: kitId,
                          ),
                      child: const Text('Ajouter à la liste'),
                    )
                  else if (review.paint == null)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text(
                        'pas dans le catalogue',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    TextButton(
                      onPressed: () => openShoppingList(context),
                      child: const Text('Voir la liste d’achats'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.color = AppColors.textSecondary});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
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

/// One colour to paint on several parts, with "Cocher peintes".
class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.review,
    required this.text,
    required this.background,
    required this.onTick,
  });

  final ColourGroup group;
  final SwatchReview? review;
  final String text;
  final Color background;
  final VoidCallback onTick;

  @override
  Widget build(BuildContext context) {
    final many = group.placements.length > 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SwatchDot(number: group.swatch.number, color: review?.color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
              backgroundColor: AppColors.surface,
            ),
            onPressed: onTick,
            child: Text(many ? 'Cocher peintes' : 'Cocher peinte'),
          ),
        ],
      ),
    );
  }
}
