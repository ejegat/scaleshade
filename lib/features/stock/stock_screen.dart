import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Brand;
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/count_stepper.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_page.dart';
import '../../core/widgets/text_input_dialog.dart';
import 'add_pot_screen.dart';
import 'stock_repository.dart';

/// Which kind of items the stock shows.
enum _Kind { all, paints, consumables }

/// Which pots the stock shows.
enum _Pots { all, closed, opened, empty }

/// Stock (screen 9): paints and consumables, one entry each with its pots
/// (total, closed, opened), changed with − / +. Search, kind, brand and pot
/// filters.
class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  String _query = '';
  _Kind _kind = _Kind.all;

  /// Brand filter; null shows all brands.
  int? _brandId;

  _Pots _pots = _Pots.all;

  StockRepository get _repo => ref.read(stockRepositoryProvider);

  void _openAddPot() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const AddPotScreen(),
      ),
    );
  }

  Future<void> _remove(StockLine line) async {
    await _repo.remove(line.item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${line.label} retiré du stock.'),
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () => _repo.restore(line.item),
          ),
        ),
      );
  }

  Future<void> _rename(StockLine line) async {
    final name = await showTextInputDialog(
      context,
      title: 'Renommer le consommable',
      label: 'Nom',
      initialValue: line.label,
      confirmLabel: 'Renommer',
    );
    if (name == null || name.trim().isEmpty) return;
    await _repo.renameConsumable(line.item.id, name);
  }

  @override
  Widget build(BuildContext context) {
    final stock = ref.watch(stockProvider);
    final lines = stock.value ?? const <StockLine>[];

    final paints = lines.where((l) => !l.isConsumable).length;
    final empty = lines.where((l) => l.item.total == 0).length;

    // Brand filters: only brands present in the stock, in catalogue order.
    final brands = <int, Brand>{
      for (final l in lines)
        if (l.paint case final p?) p.brand.id: p.brand,
    };
    if (_brandId != null && !brands.containsKey(_brandId)) _brandId = null;

    final visible = lines
        .where(
          (l) =>
              switch (_kind) {
                _Kind.all => true,
                _Kind.paints => !l.isConsumable,
                _Kind.consumables => l.isConsumable,
              } &&
              (_brandId == null || l.paint?.brand.id == _brandId) &&
              switch (_pots) {
                _Pots.all => true,
                _Pots.closed => l.item.closedCount > 0,
                _Pots.opened => l.item.openedCount > 0,
                _Pots.empty => l.item.total == 0,
              } &&
              l.matches(_query),
        )
        .toList();

    return SectionPage(
      title: 'Stock',
      subtitle: stock.hasValue
          ? [
              plural(paints, 'peinture'),
              plural(lines.length - paints, 'consommable'),
              if (empty > 0) '$empty vide${empty > 1 ? 's' : ''}',
            ].join(' · ')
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
                    hintText: 'Code ou nom (XF-62, olive, apprêt…)',
                  ),
                ),
              ),
              for (final (kind, label) in [
                (_Kind.all, 'Tout'),
                (_Kind.paints, 'Peintures'),
                (_Kind.consumables, 'Consommables'),
              ]) ...[
                const SizedBox(width: 10),
                PillButton(
                  label: label,
                  selected: _kind == kind,
                  onTap: () => setState(() => _kind = kind),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (_kind != _Kind.consumables) ...[
                      PillButton(
                        label: 'Toutes marques',
                        selected: _brandId == null,
                        onTap: () => setState(() => _brandId = null),
                      ),
                      for (final brand in brands.values)
                        PillButton(
                          label: brand.name,
                          selected: _brandId == brand.id,
                          onTap: () => setState(() => _brandId = brand.id),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 16),
              for (final (pots, label) in [
                (_Pots.all, 'Tous'),
                (_Pots.closed, 'Fermés'),
                (_Pots.opened, 'Ouverts'),
                (_Pots.empty, 'Vides'),
              ]) ...[
                const SizedBox(width: 10),
                PillButton(
                  label: label,
                  selected: _pots == pots,
                  onTap: () => setState(() => _pots = pots),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: switch (stock) {
              AsyncValue(hasValue: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when lines.isEmpty => const ComingSoon(
                icon: Icons.format_color_fill_outlined,
                message:
                    'Rien en stock pour l’instant.\n'
                    'Touchez « Ajouter » pour entrer vos pots et '
                    'consommables un par un.',
              ),
              _ => _StockTable(
                lines: visible,
                onCounts: (line, closed, opened) => _repo.setCounts(
                  line.item.id,
                  closed: closed,
                  opened: opened,
                ),
                onRemove: _remove,
                onRename: _rename,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _StockTable extends StatelessWidget {
  const _StockTable({
    required this.lines,
    required this.onCounts,
    required this.onRemove,
    required this.onRename,
  });

  final List<StockLine> lines;
  final void Function(StockLine, int closed, int opened) onCounts;
  final ValueChanged<StockLine> onRemove;
  final ValueChanged<StockLine> onRename;

  @override
  Widget build(BuildContext context) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return ListTable(
      columns: const [
        TableColumn('Teinte', width: 56),
        TableColumn('Marque', width: 130),
        TableColumn('Code', width: 110),
        TableColumn('Nom'),
        TableColumn('Fermés', width: 176),
        TableColumn('Ouverts', width: 176),
        TableColumn('Total', width: 72),
        TableColumn('', width: 56),
      ],
      rowCount: lines.length,
      onRowTap: (i) {
        if (lines[i].isConsumable) onRename(lines[i]);
      },
      footer: TableHint(
        lines.isEmpty
            ? 'Rien ne correspond à la recherche.'
            : 'Changez les pots avec − et +. À 0 pot, la ligne reste '
                  '(« vide ») ; elle passe dans la liste d’achats si une '
                  'maquette en a besoin.',
      ),
      cellsOf: (i) {
        final line = lines[i];
        final item = line.item;
        final paint = line.paint;
        return [
          Align(
            alignment: Alignment.centerLeft,
            child: paint == null
                ? const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.textSecondary,
                  )
                : ColorTile(color: Color(paint.paint.color)),
          ),
          Text(
            paint?.brand.name ?? 'Consommable',
            overflow: TextOverflow.ellipsis,
            style: paint == null ? secondary : null,
          ),
          Text(
            paint?.paint.code ?? '',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                paint?.paint.name ?? line.label,
                overflow: TextOverflow.ellipsis,
              ),
              if (paint != null)
                Text(
                  paint.paint.range,
                  overflow: TextOverflow.ellipsis,
                  style: secondary,
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: CountStepper(
              value: item.closedCount,
              onChanged: (v) => onCounts(line, v, item.openedCount),
              decreaseLabel: 'Un pot fermé de moins',
              increaseLabel: 'Un pot fermé de plus',
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: CountStepper(
              value: item.openedCount,
              onChanged: (v) => onCounts(line, item.closedCount, v),
              decreaseLabel: 'Un pot ouvert de moins',
              increaseLabel: 'Un pot ouvert de plus',
            ),
          ),
          item.total == 0
              ? const Text(
                  'vide',
                  style: TextStyle(
                    color: AppColors.missingText,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : Text(
                  '${item.total}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
          IconButton(
            onPressed: () => onRemove(line),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Retirer du stock',
          ),
        ];
      },
    );
  }
}
