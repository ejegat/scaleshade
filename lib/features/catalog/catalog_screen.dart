import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/list_table.dart' show TableHint;
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/section_page.dart';
import 'add_paint_dialog.dart';
import 'catalog_manage_screen.dart';
import 'catalog_repository.dart';
import 'match_repository.dart';
import 'paint_matches_dialog.dart';
import '../stock/pot_count.dart';

/// Paint catalogue of all brands, owned or not.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _query = '';

  /// Brand filter; null shows all brands.
  int? _brandId;

  @override
  Widget build(BuildContext context) {
    final brands = ref.watch(brandsProvider).value ?? const [];
    final catalog = ref.watch(catalogProvider);
    final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
    final entries = catalog.value ?? const <CatalogEntry>[];
    // The filtered brand may have been deleted in "Gérer le catalogue".
    if (brands.isNotEmpty && !brands.any((b) => b.id == _brandId)) {
      _brandId = null;
    }
    final visible = entries
        .where(
          (e) =>
              (_brandId == null || e.brand.id == _brandId) && e.matches(_query),
        )
        .toList();

    return SectionPage(
      title: 'Catalogue',
      subtitle: catalog.hasValue
          ? '${plural(brands.length, 'marque')} · '
                '${plural(entries.length, 'peinture')}'
          : null,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UnderlineButton(
            label: 'Gérer',
            icon: Icons.tune,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => const CatalogManageScreen(),
              ),
            ),
          ),
          const SizedBox(width: NuancierMetrics.gapL),
          SwatchButton(
            label: 'Ajouter une référence',
            icon: Icons.add,
            onPressed: brands.isEmpty
                ? null
                : () => showAddPaintDialog(
                    context,
                    brands: brands,
                    brandId: _brandId,
                  ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (text) => setState(() => _query = text),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Code ou nom (XF-62, olive…)',
            ),
          ),
          const SizedBox(height: NuancierMetrics.gapM),
          FilterGroup(
            title: 'Marque',
            child: FilterTabs<int?>(
              options: [
                const FilterOption(null, 'Toutes'),
                for (final brand in brands) FilterOption(brand.id, brand.name),
              ],
              selected: _brandId,
              onSelected: (id) => setState(() => _brandId = id),
            ),
          ),
          const SizedBox(height: NuancierMetrics.gapL),
          Expanded(
            child: catalog.hasValue
                ? _CatalogList(
                    visible,
                    brands: brands,
                    matches: matches,
                    showBrand: _brandId == null,
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
    );
  }
}

/// The catalogue as paint cards (Nuancier, as the Stock screen): colour
/// strip, code, brand and name, stock status; the number of matches on the
/// right. A small grey title opens each brand and range.
class _CatalogList extends StatelessWidget {
  const _CatalogList(
    this.entries, {
    required this.brands,
    required this.matches,
    required this.showBrand,
  });

  final List<CatalogEntry> entries;
  final List<Brand> brands;
  final MatchIndex matches;

  /// False when one brand is filtered: the group title would repeat it.
  final bool showBrand;

  /// Entries come sorted by brand and range: a title starts each group.
  bool _startsGroup(int i) {
    if (i == 0) return true;
    final a = entries[i - 1];
    final b = entries[i];
    return a.brand.id != b.brand.id || a.paint.range != b.paint.range;
  }

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final text = Theme.of(context).textTheme;
    return ListView.builder(
      itemCount: entries.length + 1,
      itemBuilder: (context, i) {
        if (i == entries.length) {
          return TableHint(
            entries.isEmpty
                ? 'Aucune peinture ne correspond à la recherche.'
                : 'Touchez une peinture pour voir et enregistrer ses '
                      'correspondances, ou modifier la référence. Les teintes '
                      'sont des aperçus approximatifs.',
          );
        }
        final entry = entries[i];
        final links = matches.of(entry.paint.id).length;
        return Padding(
          padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_startsGroup(i))
                Padding(
                  padding: EdgeInsets.only(
                    top: i == 0 ? 0 : NuancierMetrics.gapM,
                    bottom: NuancierMetrics.gapXs,
                  ),
                  child: Text(
                    showBrand
                        ? '${entry.brand.name} · ${entry.paint.range}'
                        : entry.paint.range,
                    style: text.labelMedium?.copyWith(color: style.mutedText),
                  ),
                ),
              PaintCard(
                key: ValueKey(entry.paint.id),
                dense: true,
                paintColor: Color(entry.paint.color),
                brand: entry.brand.name,
                code: entry.paint.code,
                name: entry.paint.name,
                statusTone: stockTone(entry.stock),
                statusLabel: stockText(entry.stock),
                onTap: () => showPaintMatchesDialog(
                  context,
                  brands: brands,
                  entry: entry,
                ),
                trailing: links == 0
                    ? null
                    : Semantics(
                        label: links == 1
                            ? '1 correspondance'
                            : '$links correspondances',
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.link, size: 20, color: style.ink),
                            const SizedBox(width: NuancierMetrics.gapXs),
                            Text(
                              '$links',
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
