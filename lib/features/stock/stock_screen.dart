import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_page.dart';
import '../catalog/catalog_repository.dart';
import 'add_pot_screen.dart';
import 'pot_status.dart';
import 'stock_item_dialog.dart';
import 'stock_repository.dart';

/// Paint stock (screen 9): search, brand and usual filters, one line per
/// reference.
class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  String _query = '';

  /// Brand filter; null shows all brands.
  int? _brandId;
  bool _usualOnly = false;

  void _openAddPot() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const AddPotScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stock = ref.watch(stockProvider);
    final entries = stock.value ?? const [];

    final inStock = entries.where((e) => e.stock!.potCount > 0);
    final potTotal = inStock.fold(0, (sum, e) => sum + e.stock!.potCount);

    // Brand filters: only brands present in the stock, in catalogue order.
    final brands = <int, Brand>{for (final e in entries) e.brand.id: e.brand};
    if (_brandId != null && !brands.containsKey(_brandId)) _brandId = null;

    final visible = entries
        .where(
          (e) =>
              (_brandId == null || e.brand.id == _brandId) &&
              (!_usualOnly || e.stock!.isUsual) &&
              e.matches(_query),
        )
        .toList();

    return SectionPage(
      title: 'Stock de peintures',
      subtitle: stock.hasValue
          ? '${plural(inStock.length, 'référence')} · '
                '${plural(potTotal, 'pot')}'
          : null,
      action: FilledButton.icon(
        onPressed: _openAddPot,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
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
              for (final brand in brands.values) ...[
                const SizedBox(width: 10),
                PillButton(
                  label: brand.name,
                  selected: _brandId == brand.id,
                  onTap: () => setState(() => _brandId = brand.id),
                ),
              ],
              const SizedBox(width: 10),
              PillButton(
                label: 'Habituelles',
                selected: _usualOnly,
                onTap: () => setState(() => _usualOnly = !_usualOnly),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: switch (stock) {
              AsyncValue(hasValue: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when entries.isEmpty => const ComingSoon(
                icon: Icons.format_color_fill_outlined,
                message:
                    'Aucun pot pour l’instant.\n'
                    'Touchez « Ajouter » pour entrer vos pots un par un.',
              ),
              _ => _StockTable(visible),
            },
          ),
        ],
      ),
    );
  }
}

class _StockTable extends StatelessWidget {
  const _StockTable(this.entries);

  final List<CatalogEntry> entries;

  @override
  Widget build(BuildContext context) {
    return ListTable(
      columns: const [
        TableColumn('Teinte', width: 56),
        TableColumn('Marque', width: 120),
        TableColumn('Code', width: 120),
        TableColumn('Nom'),
        TableColumn('Pots', width: 220),
        TableColumn('Habituelle', width: 110),
      ],
      rowCount: entries.length,
      onRowTap: (i) => showStockItemDialog(context, entries[i]),
      footer: TableHint(
        entries.isEmpty
            ? 'Aucune peinture ne correspond à la recherche.'
            : 'Touchez une ligne pour ouvrir un pot, le terminer ou modifier.',
      ),
      cellsOf: (i) {
        final entry = entries[i];
        final item = entry.stock!;
        final status = potStatus(item);
        return [
          Align(
            alignment: Alignment.centerLeft,
            child: ColorTile(color: Color(entry.paint.color)),
          ),
          Text(entry.brand.name, overflow: TextOverflow.ellipsis),
          Text(
            entry.paint.code,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.paint.name, overflow: TextOverflow.ellipsis),
              Text(
                entry.paint.range,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: item.potCount == 0
                  ? '0 pot · '
                  : '${plural(item.potCount, 'pot')} · ',
              children: [
                TextSpan(
                  text: status.text,
                  style: TextStyle(
                    fontSize: 13,
                    color: status.warning
                        ? AppColors.missingText
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          item.isUsual
              ? const Row(
                  children: [
                    Icon(Icons.push_pin, size: 18, color: AppColors.text),
                    SizedBox(width: 6),
                    Text('Oui', style: TextStyle(fontWeight: FontWeight.w600)),
                  ],
                )
              : const Text(
                  'Non',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
        ];
      },
    );
  }
}
