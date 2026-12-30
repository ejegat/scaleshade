/// Tab « Comparaison » of « Schémas » (brick 9c): one row per colour of the
/// original, one column per variant. Read only; a cell opens the matching.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/export/export_document.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import 'comparison.dart';
import 'matching_screen.dart';
import 'variant_data.dart';

class ComparisonView extends ConsumerWidget {
  const ComparisonView({super.key, required this.kitId});

  final int kitId;

  Future<void> _export(BuildContext context, Comparison comparison) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await shareDocument(
        comparisonDocument(comparison, date: DateTime.now()),
        ExportFormat.markdown,
        fileBase: 'schemas-scaleshade',
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('L’export a échoué : $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comparison = ref.watch(comparisonProvider(kitId));
    if (comparison == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final Comparison(:rows, :variants, :originalSheets, :variantSheets) =
        comparison;
    if (variants.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          'Créez une variante dans l’onglet Schémas : elle se comparera ici à '
          'l’original, couleur par couleur.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    void open(int variant, [ComparedRow? row]) => openMatching(
      context,
      kitId,
      variants[variant].variant!.id,
      swatchId: row?.original?.swatch.id,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListTable(
              columns: [
                TableColumn(schemeTitle(comparison.original)),
                for (final v in variants) TableColumn(schemeTitle(v)),
              ],
              rowCount: rows.length + (originalSheets == null ? 0 : 1),
              cellsOf: (i) => i < rows.length
                  ? [
                      _original(rows[i]),
                      for (final (v, cell) in rows[i].cells.indexed)
                        _Tappable(
                          onTap: cell == null ? null : () => open(v, rows[i]),
                          child: cell == null ? const _None() : _cell(cell),
                        ),
                    ]
                  : [
                      _Lines('Planche(s)', originalSheets!),
                      for (final (v, sheets) in variantSheets.indexed)
                        _Tappable(
                          onTap: () => open(v),
                          child: Text(
                            sheets,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
              footer: const TableHint(
                'Croix rouge : pas de pot pour cette couleur dans le stock. '
                'Touchez une case pour ouvrir la variante sur cette couleur.',
              ),
            ),
          ),
          const SizedBox(height: NuancierMetrics.gapM),
          Align(
            alignment: Alignment.centerRight,
            child: UnderlineButton(
              label: 'Exporter en Markdown',
              onPressed: () => _export(context, comparison),
            ),
          ),
        ],
      ),
    );
  }

  Widget _original(ComparedRow row) => switch (row.original) {
    null => const _None(),
    final r => Row(
      children: [
        _Dot(r),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: _Lines(
            r.swatch.manualCode,
            row.inOriginal
                ? r.manualPaint?.shownName ?? ''
                : 'schéma ${r.swatch.scheme}',
          ),
        ),
      ],
    ),
  };

  Widget _cell(ComparedCell cell) {
    if (cell.unchanged) {
      return const Text(
        'inchangée',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }
    final colours = cell.colours;
    // Past three, the codes say the others.
    return Row(
      children: [
        for (final r in colours.take(3)) ...[
          _Dot(r),
          const SizedBox(width: NuancierMetrics.gapXs),
        ],
        const SizedBox(width: NuancierMetrics.gapXs),
        Expanded(
          child: _Lines(
            [for (final r in colours) r.swatch.manualCode].join(' · '),
            cell.toShare > 0
                ? '${cell.toShare} à répartir'
                : colours.length == 1
                ? colours.single.manualPaint?.shownName ?? ''
                : 'répartie',
            alert: cell.toShare > 0,
          ),
        ),
      ],
    );
  }
}

/// The whole height of its row answers.
class _Tappable extends StatelessWidget {
  const _Tappable({required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: SizedBox(
      height: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(right: NuancierMetrics.gapM),
        child: Align(alignment: Alignment.centerLeft, child: child),
      ),
    ),
  );
}

class _None extends StatelessWidget {
  const _None();

  @override
  Widget build(BuildContext context) =>
      const Text('—', style: TextStyle(color: AppColors.textSecondary));
}

/// A code in bold, what it is in grey under it.
class _Lines extends StatelessWidget {
  const _Lines(this.first, this.second, {this.alert = false});

  final String first;
  final String second;
  final bool alert;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        first,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      if (second.isNotEmpty)
        Text(
          second,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: alert ? AppColors.toCheckText : AppColors.textSecondary,
          ),
        ),
    ],
  );
}

/// The colour's dot, crossed in red at its corner when no pot can paint it.
class _Dot extends StatelessWidget {
  const _Dot(this.review);

  final SwatchReview review;

  @override
  Widget build(BuildContext context) {
    final missing = review.status == SwatchStatus.missing;
    final swatch = review.swatch;
    return Semantics(
      label:
          'Couleur ${swatch.label}, ${swatch.manualCode}'
          '${missing ? ', manquante' : ''}',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SwatchDot(number: swatch.label, color: review.color),
          if (missing)
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                decoration: BoxDecoration(
                  color: context.nuancier.missing,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                child: const Icon(
                  Icons.close,
                  size: 12,
                  color: AppColors.surface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
