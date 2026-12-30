/// « Choix des cibles » (docs/specs_variantes.md §4): the colour a variant
/// asks for, from the stock, the equivalents of the original colour or the
/// whole catalogue; a code or a mix typed; or another palette colour.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../../core/widgets/swatch_dot.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../catalog/paint_tile.dart';
import '../palette/palette_review.dart';
import 'variant_data.dart';
import 'variant_repository.dart';

sealed class TargetChoice {
  const TargetChoice();
}

/// A paint of the catalogue, a code or a mix.
class ColourTarget extends TargetChoice {
  const ColourTarget(this.asked);

  final AskedColour asked;
}

/// Another colour of the original (« Utiliser une autre pastille »).
class SwatchTarget extends TargetChoice {
  const SwatchTarget(this.swatchId);

  final int swatchId;
}

/// Asks the colour that replaces [from] (null: one more colour, for a
/// touch-up); [others] are the palette colours that could do. [subtitle]
/// recalls what is concerned (« 14 pièces concernées »). [adding]: the
/// colour comes on top of those [from] already becomes. Null if cancelled.
Future<TargetChoice?> showTargetDialog(
  BuildContext context, {
  SwatchReview? from,
  List<SwatchReview> others = const [],
  String? subtitle,
  bool adding = false,
}) => showDialog<TargetChoice>(
  context: context,
  builder: (_) => _TargetDialog(
    from: from,
    others: others,
    subtitle: subtitle,
    adding: adding,
  ),
);

enum _Source { stock, equivalents, catalogue, code, swatch }

class _TargetDialog extends ConsumerStatefulWidget {
  const _TargetDialog({
    required this.from,
    required this.others,
    required this.subtitle,
    required this.adding,
  });

  final SwatchReview? from;
  final List<SwatchReview> others;
  final String? subtitle;

  /// « + Ajouter une couleur »: one more for [from] (brick 9b).
  final bool adding;

  @override
  ConsumerState<_TargetDialog> createState() => _TargetDialogState();
}

class _TargetDialogState extends ConsumerState<_TargetDialog> {
  final _search = TextEditingController();
  final _code = TextEditingController();
  _Source _source = _Source.stock;
  TargetChoice? _choice;

  @override
  void dispose() {
    _search.dispose();
    _code.dispose();
    super.dispose();
  }

  bool _isPaint(CatalogEntry entry) => switch (_choice) {
    ColourTarget(:final asked) => asked.paintId == entry.paint.id,
    _ => false,
  };

  Widget _paint(CatalogEntry entry, {ConfidenceChip? confidence}) =>
      PaintChoiceCard(
        entry: entry,
        selected: _isPaint(entry),
        onTap: () => setState(
          () => _choice = ColourTarget((
            paintId: entry.paint.id,
            code: entry.paint.code,
          )),
        ),
        trailing: confidence,
      );

  @override
  Widget build(BuildContext context) {
    final from = widget.from;
    final manual = from?.manualPaint;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 760,
        height: 700,
        child: Padding(
          padding: const EdgeInsets.all(NuancierMetrics.gapL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (from != null) ...[
                    SwatchDot(number: from.swatch.label, color: from.color),
                    const SizedBox(width: NuancierMetrics.gapM),
                  ],
                  Expanded(
                    child: Text(
                      from == null
                          ? 'Nouvelle couleur'
                          : widget.adding
                          ? '${from.swatch.manualCode} devient aussi…'
                          : '${from.swatch.manualCode} devient…',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  if (widget.subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                ],
              ),
              const SizedBox(height: NuancierMetrics.gapM),
              FilterTabs<_Source>(
                options: [
                  const FilterOption(_Source.stock, 'En stock'),
                  if (manual != null)
                    const FilterOption(_Source.equivalents, 'Équivalents'),
                  const FilterOption(_Source.catalogue, 'Tout le nuancier'),
                  const FilterOption(_Source.code, 'Code ou mélange'),
                  if (widget.others.isNotEmpty)
                    const FilterOption(_Source.swatch, 'Autre pastille'),
                ],
                selected: _source,
                onSelected: (s) => setState(() => _source = s),
              ),
              const SizedBox(height: NuancierMetrics.gapM),
              Expanded(child: _body(manual)),
              const SizedBox(height: NuancierMetrics.gapM),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  UnderlineButton(
                    label: 'Annuler',
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: NuancierMetrics.gapL),
                  SwatchButton(
                    label: 'Choisir cette couleur',
                    onPressed: _choice == null
                        ? null
                        : () => Navigator.pop(context, _choice),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(CatalogEntry? manual) {
    switch (_source) {
      case _Source.stock || _Source.catalogue:
        final catalog = ref.watch(catalogProvider).value ?? const [];
        final query = _search.text.trim();
        final results = [
          for (final e in catalog)
            if ((_source == _Source.catalogue || isOwned(e)) &&
                e.matches(query))
              e,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Marque, code ou nom',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            Expanded(
              child: results.isEmpty
                  ? PickerHint(
                      _source == _Source.stock
                          ? 'Aucune peinture en stock ne correspond : cherchez '
                                'dans « Tout le nuancier ».'
                          : 'Aucune référence ne correspond : tapez-la dans '
                                '« Code ou mélange ».',
                    )
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (_, i) => _paint(results[i]),
                    ),
            ),
          ],
        );
      case _Source.equivalents:
        final byId = {
          for (final e in ref.watch(catalogProvider).value ?? const [])
            e.paint.id: e as CatalogEntry,
        };
        final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
        final equivalents = [
          for (final e in matches.of(manual!.paint.id))
            if (byId[e.paintId] case final entry?)
              (entry: entry, confidence: e.confidence),
        ]..sort((a, b) => a.confidence.rank.compareTo(b.confidence.rank));
        final near = nearestOwned(
          manual.paint.color,
          byId.values,
          exclude: {
            manual.paint.id,
            for (final e in equivalents) e.entry.paint.id,
          },
        );
        return ListView(
          children: [
            SectionTitle('Correspondances de ${manual.label}'),
            if (equivalents.isEmpty)
              const PickerHint('Aucune correspondance enregistrée.'),
            for (final e in equivalents)
              _paint(e.entry, confidence: ConfidenceChip(e.confidence)),
            const SizedBox(height: NuancierMetrics.gapL),
            const SectionTitle('Teintes voisines en stock'),
            if (near.isEmpty)
              const PickerHint('Aucune teinte voisine en stock.'),
            for (final entry in near) _paint(entry),
          ],
        );
      case _Source.code:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _code,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Code ou mélange',
                hintText: 'ex. C215, XF-1 + XF-2 (50/50)',
              ),
              onChanged: (text) => setState(
                () => _choice = text.trim().isEmpty
                    ? null
                    : ColourTarget((paintId: null, code: text)),
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapS),
            const PickerHint(
              'Pour une peinture absente du nuancier ou un mélange : elle ne '
              'compte pas dans les achats.',
            ),
          ],
        );
      case _Source.swatch:
        final chosen = switch (_choice) {
          SwatchTarget(:final swatchId) => swatchId,
          _ => null,
        };
        return ListView(
          children: [
            for (final r in widget.others)
              NuancierTile(
                selected: r.swatch.id == chosen,
                onTap: () =>
                    setState(() => _choice = SwatchTarget(r.swatch.id)),
                child: Padding(
                  padding: const EdgeInsets.all(NuancierMetrics.gapM),
                  child: Row(
                    children: [
                      SwatchDot(number: r.swatch.label, color: r.color),
                      const SizedBox(width: NuancierMetrics.gapM),
                      Text(
                        r.swatch.manualCode,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: NuancierMetrics.gapM),
                      Expanded(
                        child: Text(
                          r.swatch.id == widget.from?.swatch.id
                              ? 'garder la couleur d’origine'
                              : r.paint?.labelWithName ?? 'sans peinture',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
    }
  }
}
