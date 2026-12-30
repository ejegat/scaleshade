/// A decal session (brick 10c-2, docs/specs_decalques.md §5): gloss
/// varnish, the decals of its steps (and those painted instead), matt
/// varnish. Opened from the planning; the decals are ticked as in the
/// step's « Décalques » block.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show ConsumableKind, DecalDamageOutcome;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../kits/kit_repository.dart';
import '../palette/scheme.dart';
import '../placements/decal_repository.dart';
import '../stock/consumable_kinds.dart';
import '../steps/marking_steps.dart';
import 'decal_block.dart';
import 'decal_sessions.dart';
import 'workbench_providers.dart';

/// Opens the session that contains [stepId] (an assembly or marking step).
Future<void> openDecalSession(BuildContext context, int kitId, int stepId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DecalSessionScreen(kitId: kitId, stepId: stepId),
      ),
    );

class DecalSessionScreen extends ConsumerWidget {
  const DecalSessionScreen({
    super.key,
    required this.kitId,
    required this.stepId,
  });

  final int kitId;

  /// A step of the session: the session is found again at each build, so
  /// it follows the decals ticked.
  final int stepId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(kitProgressProvider(kitId));
    final sessions = ref.watch(decalSessionsProvider(kitId));
    final session = sessions.where((s) => s.contains(stepId)).firstOrNull;
    final sheets = ref.watch(decalSheetsProvider(kitId)).value ?? const [];
    final reviews =
        ref.watch(resolvedSchemeProvider(kitId))?.byOriginal ?? const {};
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == kitId)
        .firstOrNull;
    final title = session?.title(progress.numberOf) ?? 'Séance décalques';
    final missing = ref.watch(missingDecalSuppliesProvider(kitId));
    String? lacking(ConsumableKind kind) => missing.contains(kind)
        ? 'Aucun ${kind.lowerLabel} en stock : à acheter.'
        : null;

    String where(int id) => session?.marking?.step.id == id
        ? markingName(session!.marking!.step.scheme).toLowerCase()
        : 'étape ${progress.numberOf(id)}';
    String heading(int id) => where(id).toUpperCase();

    final painted = [
      for (final d in session?.decals ?? const <PlacedDecal>[])
        if (d.outcome == DecalDamageOutcome.painted) d,
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(kitName: kit?.name ?? '', title: title),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                    child: Card(
                      child: session == null
                          ? const Center(
                              child: Text(
                                'Plus aucun décalque dans cette séance.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.all(24),
                              children: [
                                Text(
                                  '${session.done} / ${session.total} posés'
                                  '${session.finished ? ' · séance terminée' : ''}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: NuancierMetrics.gapM),
                                _Moment(
                                  number: 1,
                                  title: 'Vernis brillant',
                                  detail:
                                      'Sur les pièces peintes et sèches, '
                                      'là où vont les décalques.',
                                  missing: lacking(ConsumableKind.glossVarnish),
                                ),
                                _Moment(
                                  number: 2,
                                  title: 'Décalques',
                                  missing: lacking(
                                    ConsumableKind.decalSoftener,
                                  ),
                                ),
                                if (painted.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 36,
                                      bottom: 8,
                                    ),
                                    child: Text(
                                      'À peindre à la place, après le vernis '
                                      'brillant : '
                                      '${[
                                        for (final d in painted) '${d.number} (${[for (final id in d.swatchIds) reviews[id]?.swatch.manualCode ?? '?'].join(', ')})',
                                      ].join(' · ')}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                for (final id in session.allStepIds)
                                  if (session.decals
                                          .where(
                                            (d) => d.placement.stepId == id,
                                          )
                                          .toList()
                                      case final decals when decals.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 36,
                                        bottom: 8,
                                      ),
                                      child: DecalBlock(
                                        key: Key('session-step-$id'),
                                        title: heading(id),
                                        varnish: false,
                                        decals: decals,
                                        sheets: sheets,
                                        reviews: reviews,
                                        onToggle: (d) => toggleDecalAt(
                                          context,
                                          ref,
                                          kitId,
                                          d,
                                          where(id),
                                          sheets,
                                        ),
                                        onDamaged: (d) => markDecalDamaged(
                                          context,
                                          ref,
                                          kitId,
                                          d,
                                          where(id),
                                          sheets,
                                        ),
                                      ),
                                    ),
                                _Moment(
                                  number: 3,
                                  title: 'Vernis mat',
                                  detail:
                                      'Une fois les décalques secs, pour '
                                      'les fondre et uniformiser l’aspect.',
                                  missing: lacking(ConsumableKind.mattVarnish),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the three moments of the session (nothing stored for the
/// varnish: a reminder).
class _Moment extends StatelessWidget {
  const _Moment({
    required this.number,
    required this.title,
    this.detail,
    this.missing,
  });

  final int number;
  final String title;
  final String? detail;

  /// The product of the moment is not in stock (brick 10d).
  final String? missing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.text, width: 1.5),
            ),
            child: Text(
              '$number',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detail case final d?)
                  Text(
                    d,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (missing case final m?)
                  Text(
                    m,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.missingText,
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

class _Header extends StatelessWidget {
  const _Header({required this.kitName, required this.title});

  final String kitName;
  final String title;

  @override
  Widget build(BuildContext context) {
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
            tooltip: 'Retour au planning',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$kitName · Planning',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  'Séance décalques · $title',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
