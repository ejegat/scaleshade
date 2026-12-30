import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../../core/database/app_database.dart'
    show MatchConfidence, MatchSource;
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../catalog/paint_tile.dart';
import 'palette_review.dart';
import '../variants/variant_data.dart' show SwatchLabel;

/// What the paint picker returns: the paint chosen (null to follow the
/// automatic proposal again) and, when Eric wants it, the confidence of the
/// match to remember between the manual's paint and this one.
typedef PaintPick = ({int? paintId, MatchConfidence? remember});

/// Opens the picker to choose the paint of a palette colour ("Changer").
/// Returns null if cancelled.
Future<PaintPick?> showPaintPicker(
  BuildContext context, {
  required SwatchReview review,
}) {
  return showDialog<PaintPick>(
    context: context,
    builder: (_) => _PaintPicker(review: review),
  );
}

class _PaintPicker extends ConsumerStatefulWidget {
  const _PaintPicker({required this.review});

  final SwatchReview review;

  @override
  ConsumerState<_PaintPicker> createState() => _PaintPickerState();
}

class _PaintPickerState extends ConsumerState<_PaintPicker> {
  final _search = TextEditingController();
  bool _ownedOnly = true;
  int? _selectedId;

  /// Match to remember with the choice; null for "this kit only".
  MatchConfidence? _remember;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(CatalogEntry entry) => setState(() {
    _selectedId = entry.paint.id;
    _remember = null;
  });

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final manual = review.manualPaint;
    final catalog = ref.watch(catalogProvider).value ?? const [];
    final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
    final byId = {for (final e in catalog) e.paint.id: e};
    final selected = byId[_selectedId];

    // Equivalents of the manual's paint, owned ones first.
    final equivalents = manual == null
        ? const <Equivalent>[]
        : (matches.of(manual.paint.id)..sort((a, b) {
            final owned = (isOwned(byId[b.paintId]) ? 1 : 0).compareTo(
              isOwned(byId[a.paintId]) ? 1 : 0,
            );
            return owned != 0
                ? owned
                : a.confidence.rank.compareTo(b.confidence.rank);
          }));
    final neighbours = manual == null
        ? const <CatalogEntry>[]
        : nearestOwned(
            manual.paint.color,
            catalog,
            exclude: {manual.paint.id, for (final e in equivalents) e.paintId},
          );
    final query = _search.text.trim();
    final results = [
      for (final e in catalog)
        if ((!_ownedOnly || isOwned(e)) && e.matches(query)) e,
    ];

    // Ask whether to remember the match only when it is new.
    final askRemember =
        selected != null &&
        manual != null &&
        selected.paint.id != manual.paint.id &&
        matches.between(manual.paint.id, selected.paint.id) == null;

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 1040,
        height: 700,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(review),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        if (review.isChosen) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: UnderlineButton(
                              onPressed: () => Navigator.pop<PaintPick>(
                                context,
                                (paintId: null, remember: null),
                              ),
                              icon: Icons.auto_mode,
                              label: 'Revenir à la proposition automatique',
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                        if (manual == null)
                          Text(
                            'Le code ${review.swatch.manualCode} n’est pas dans '
                            'le nuancier : cherchez une peinture à droite.',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          )
                        else ...[
                          SectionTitle('Correspondances de ${manual.label}'),
                          if (equivalents.isEmpty)
                            const PickerHint(
                              'Aucune correspondance enregistrée pour cette '
                              'référence. Choisissez une peinture : vous '
                              'pourrez la retenir comme correspondance.',
                            ),
                          for (final e in equivalents)
                            if (byId[e.paintId] case final entry?)
                              PaintChoiceCard(
                                entry: entry,
                                selected: entry.paint.id == _selectedId,
                                onTap: () => _select(entry),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ConfidenceChip(e.confidence),
                                    const SizedBox(width: NuancierMetrics.gapS),
                                    Text(
                                      e.source.label,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: context.nuancier.mutedText,
                                          ),
                                    ),
                                    if (e.source == MatchSource.personal)
                                      IconButton(
                                        onPressed: () => ref
                                            .read(matchRepositoryProvider)
                                            .deletePersonal(
                                              manual.paint.id,
                                              entry.paint.id,
                                            ),
                                        icon: const Icon(
                                          Icons.link_off,
                                          size: 20,
                                        ),
                                        tooltip: 'Oublier cette correspondance',
                                      ),
                                  ],
                                ),
                              ),
                          const SizedBox(height: 24),
                          const SectionTitle('Teintes voisines en stock'),
                          const PickerHint(
                            'Aperçu indicatif : les teintes du nuancier et '
                            'de l’écran sont approximatives.',
                          ),
                          if (neighbours.isEmpty)
                            const PickerHint('Aucune teinte voisine en stock.'),
                          for (final entry in neighbours)
                            PaintChoiceCard(
                              entry: entry,
                              selected: entry.paint.id == _selectedId,
                              onTap: () => _select(entry),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: _searchPanel(results)),
                ],
              ),
            ),
            const Divider(height: 1),
            _footer(selected, manual, askRemember),
          ],
        ),
      ),
    );
  }

  Widget _header(SwatchReview review) {
    final manual = review.manualPaint;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
      child: Row(
        children: [
          SwatchDot(number: review.swatch.label, color: review.color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peinture de la couleur n° ${review.swatch.label}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  manual == null
                      ? 'Notice : ${review.swatch.manualCode}'
                      : 'Notice : ${manual.labelWithName}'
                            ' · ${ownedText(manual)}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            tooltip: 'Fermer',
          ),
        ],
      ),
    );
  }

  Widget _searchPanel(List<CatalogEntry> results) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Chercher dans le nuancier'),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Marque, code ou nom',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              PillButton(
                label: 'En stock',
                selected: _ownedOnly,
                onTap: () => setState(() => _ownedOnly = !_ownedOnly),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: results.isEmpty
                ? PickerHint(
                    _ownedOnly
                        ? 'Aucune peinture en stock ne correspond. Touchez '
                              '« En stock » pour chercher dans tout le '
                              'nuancier.'
                        : 'Aucune référence ne correspond.',
                  )
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, i) => PaintChoiceCard(
                      entry: results[i],
                      selected: results[i].paint.id == _selectedId,
                      onTap: () => _select(results[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _footer(
    CatalogEntry? selected,
    CatalogEntry? manual,
    bool askRemember,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (askRemember) ...[
            MatchConfidencePanel(
              title:
                  'Retenir comme correspondance ? ${manual!.label} ↔ '
                  '${selected!.label}',
              value: _remember,
              noneLabel: 'Non, seulement pour cette maquette',
              onChanged: (c) => setState(() => _remember = c),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  selected == null
                      ? 'Touchez une peinture pour la choisir.'
                      : 'Choisie : ${selected.labelWithName}',
                  overflow: TextOverflow.ellipsis,
                  style: selected == null
                      ? const TextStyle(color: AppColors.textSecondary)
                      : const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 16),
              UnderlineButton(
                onPressed: () => Navigator.pop(context),
                label: 'Annuler',
              ),
              const SizedBox(width: NuancierMetrics.gapM),
              SwatchButton(
                onPressed: selected == null
                    ? null
                    : () => Navigator.pop<PaintPick>(context, (
                        paintId: selected.paint.id,
                        remember: askRemember ? _remember : null,
                      )),
                label: 'Choisir cette peinture',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
