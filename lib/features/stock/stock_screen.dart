import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Brand;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/list_table.dart' show TableHint;
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_counter.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/section_page.dart';
import '../../core/widgets/status_tag.dart';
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

/// Space between two filter groups, clearly wider than between two tabs.
const double _groupGap = 32;

/// Most pots of one state, as before with the old stepper.
const int _maxPots = 99;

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
      action: SwatchButton(
        label: 'Ajouter',
        icon: Icons.add,
        onPressed: _openAddPot,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (text) => setState(() => _query = text),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Code ou nom (XF-62, olive, apprêt…)',
            ),
          ),
          const SizedBox(height: NuancierMetrics.gapM),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FilterGroup(
                title: 'Type',
                child: FilterTabs<_Kind>(
                  options: const [
                    FilterOption(_Kind.all, 'Tout'),
                    FilterOption(_Kind.paints, 'Peintures'),
                    FilterOption(_Kind.consumables, 'Consommables'),
                  ],
                  selected: _kind,
                  onSelected: (kind) => setState(() => _kind = kind),
                ),
              ),
              const SizedBox(width: _groupGap),
              Expanded(
                child: _kind == _Kind.consumables
                    ? const SizedBox.shrink()
                    : _FilterGroup(
                        title: 'Marque',
                        child: FilterTabs<int?>(
                          options: [
                            const FilterOption(null, 'Toutes'),
                            for (final brand in brands.values)
                              FilterOption(brand.id, brand.name),
                          ],
                          selected: _brandId,
                          onSelected: (id) => setState(() => _brandId = id),
                        ),
                      ),
              ),
              const SizedBox(width: _groupGap),
              _FilterGroup(
                title: 'État',
                child: FilterTabs<_Pots>(
                  options: const [
                    FilterOption(_Pots.all, 'Tous'),
                    FilterOption(_Pots.closed, 'Fermés'),
                    FilterOption(_Pots.opened, 'Ouverts'),
                    FilterOption(_Pots.empty, 'Vides'),
                  ],
                  selected: _pots,
                  onSelected: (pots) => setState(() => _pots = pots),
                ),
              ),
            ],
          ),
          const SizedBox(height: NuancierMetrics.gapL),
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
              _ => _StockList(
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

/// The stock as paint cards (style "Nuancier"): colour strip, code, brand
/// and name, pot status; closed and opened pots changed with − / + right on
/// the card.
class _StockList extends StatelessWidget {
  const _StockList({
    required this.lines,
    required this.onCounts,
    required this.onRemove,
    required this.onRename,
  });

  final List<StockLine> lines;
  final void Function(StockLine, int closed, int opened) onCounts;
  final ValueChanged<StockLine> onRemove;
  final ValueChanged<StockLine> onRename;

  /// At least one closed pot: in stock; only opened ones: opened; none:
  /// empty.
  static StatusTone _tone(StockLine line) => switch (line.item) {
    final item when item.closedCount > 0 => StatusTone.inStock,
    final item when item.openedCount > 0 => StatusTone.opened,
    _ => StatusTone.missing,
  };

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: lines.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: NuancierMetrics.gapS),
      itemBuilder: (context, i) {
        if (i == lines.length) {
          return TableHint(
            lines.isEmpty
                ? 'Rien ne correspond à la recherche.'
                : 'Changez les pots avec − et +. À 0 pot, la ligne reste '
                      '(« vide ») ; elle passe dans la liste d’achats si une '
                      'maquette en a besoin.',
          );
        }
        final line = lines[i];
        final item = line.item;
        final paint = line.paint;
        return PaintCard(
          key: ValueKey(item.id),
          paintColor: paint == null
              ? AppColors.background
              : Color(paint.paint.color),
          swatchIcon: paint == null ? Icons.inventory_2_outlined : null,
          brand: paint?.brand.name ?? 'Consommable',
          code: paint?.paint.code ?? line.label,
          name: paint == null
              ? 'touchez pour renommer'
              : '${paint.paint.name} · ${paint.paint.range}',
          statusTone: _tone(line),
          statusLabel: stockText(item),
          onTap: paint == null ? () => onRename(line) : null,
          dense: true,
          trailing: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: NuancierMetrics.gapXs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Counter(
                  label: 'Fermés',
                  child: NuancierCounter(
                    value: item.closedCount,
                    onDecrement: item.closedCount > 0
                        ? () => onCounts(
                            line,
                            item.closedCount - 1,
                            item.openedCount,
                          )
                        : null,
                    onIncrement: item.closedCount < _maxPots
                        ? () => onCounts(
                            line,
                            item.closedCount + 1,
                            item.openedCount,
                          )
                        : null,
                    decrementLabel: 'Retirer un pot fermé',
                    incrementLabel: 'Ajouter un pot fermé',
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                _Counter(
                  label: 'Ouverts',
                  child: NuancierCounter(
                    value: item.openedCount,
                    onDecrement: item.openedCount > 0
                        ? () => onCounts(
                            line,
                            item.closedCount,
                            item.openedCount - 1,
                          )
                        : null,
                    onIncrement: item.openedCount < _maxPots
                        ? () => onCounts(
                            line,
                            item.closedCount,
                            item.openedCount + 1,
                          )
                        : null,
                    decrementLabel: 'Retirer un pot ouvert',
                    incrementLabel: 'Ajouter un pot ouvert',
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                _Counter(
                  label: 'Total',
                  child: SizedBox(
                    width: 40,
                    height: NuancierMetrics.minTouchTarget,
                    child: Center(
                      child: Text(
                        '${item.total}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapS),
                UnderlineButton(
                  label: 'Retirer',
                  icon: Icons.delete_outline,
                  onPressed: () => onRemove(line),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A small caption above a counter of the card.
class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: context.nuancier.mutedText),
        ),
        const SizedBox(height: 2),
        child,
      ],
    );
  }
}

/// A group of filter tabs under a small grey title.
class _FilterGroup extends StatelessWidget {
  const _FilterGroup({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: context.nuancier.mutedText),
        ),
        child,
      ],
    );
  }
}
