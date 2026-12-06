import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_page.dart';
import 'add_paint_dialog.dart';
import 'catalog_manage_screen.dart';
import 'catalog_repository.dart';
import 'match_repository.dart';
import 'paint_matches_dialog.dart';
import '../stock/pot_state.dart';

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
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => const CatalogManageScreen(),
              ),
            ),
            icon: const Icon(Icons.tune),
            label: const Text('Gérer'),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: brands.isEmpty
                ? null
                : () => showAddPaintDialog(
                    context,
                    brands: brands,
                    brandId: _brandId,
                  ),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une référence'),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (text) => setState(() => _query = text),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Code ou nom (XF-62, olive…)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              PillButton(
                label: 'Toutes',
                selected: _brandId == null,
                onTap: () => setState(() => _brandId = null),
              ),
              for (final brand in brands) ...[
                const SizedBox(width: 10),
                PillButton(
                  label: brand.name,
                  selected: _brandId == brand.id,
                  onTap: () => setState(() => _brandId = brand.id),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: catalog.hasValue
                ? _CatalogTable(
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

class _CatalogTable extends StatelessWidget {
  const _CatalogTable(
    this.entries, {
    required this.brands,
    required this.matches,
    required this.showBrand,
  });

  final List<CatalogEntry> entries;
  final List<Brand> brands;
  final MatchIndex matches;

  /// False when one brand is filtered: the column would repeat it.
  final bool showBrand;

  /// Brand and range are written on the first row of each group only, so
  /// the list reads as sections (entries come sorted by brand and range).
  bool _startsGroup(int i, {required bool byRange}) {
    if (i == 0) return true;
    final a = entries[i - 1];
    final b = entries[i];
    return a.brand.id != b.brand.id ||
        (byRange && a.paint.range != b.paint.range);
  }

  @override
  Widget build(BuildContext context) {
    return ListTable(
      columns: [
        const TableColumn('Teinte', width: 56),
        if (showBrand) const TableColumn('Marque', width: 120),
        const TableColumn('Gamme', width: 150),
        const TableColumn('Code', width: 110),
        const TableColumn('Nom'),
        const TableColumn('Corresp.', width: 100),
        const TableColumn('En stock', width: 110),
      ],
      rowCount: entries.length,
      onRowTap: (i) =>
          showPaintMatchesDialog(context, brands: brands, entry: entries[i]),
      footer: TableHint(
        entries.isEmpty
            ? 'Aucune peinture ne correspond à la recherche.'
            : 'Touchez une ligne pour voir et enregistrer ses '
                  'correspondances, ou modifier la référence. Les teintes '
                  'sont des aperçus approximatifs.',
      ),
      cellsOf: (i) {
        final entry = entries[i];
        final stock = entry.stock;
        return [
          Align(
            alignment: Alignment.centerLeft,
            child: ColorTile(color: Color(entry.paint.color)),
          ),
          if (showBrand)
            Text(
              _startsGroup(i, byRange: false) ? entry.brand.name : '',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          Text(
            _startsGroup(i, byRange: true) ? entry.paint.range : '',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          Text(
            entry.paint.code,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(entry.paint.name, overflow: TextOverflow.ellipsis),
          if (matches.of(entry.paint.id).length case final n when n > 0)
            Row(
              children: [
                const Icon(
                  Icons.link,
                  size: 18,
                  color: AppColors.closeMatchText,
                ),
                const SizedBox(width: 6),
                Text(
                  '$n',
                  style: const TextStyle(
                    color: AppColors.closeMatchText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )
          else
            const Text('—', style: TextStyle(color: AppColors.textSecondary)),
          stock != null
              ? Text(
                  stock.state.label,
                  style: TextStyle(
                    color: hasPot(stock)
                        ? AppColors.inStockText
                        : AppColors.missingText,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : const Text(
                  '—',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
        ];
      },
    );
  }
}
