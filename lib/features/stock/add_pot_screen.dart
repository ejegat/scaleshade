import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_counter.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../catalog/add_paint_dialog.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/paint_tile.dart' show PaintChoiceCard;
import 'consumable_dialog.dart';
import 'consumable_kinds.dart';
import 'stock_repository.dart';
import '../../core/utils/paint_name.dart';

/// "Ajouter un pot" (screen 10): one screen per addition. "Suivant" saves and
/// starts the next one with the same brand and range, "Terminé" saves and
/// goes back to the stock.
class AddPotScreen extends ConsumerStatefulWidget {
  const AddPotScreen({super.key});

  @override
  ConsumerState<AddPotScreen> createState() => _AddPotScreenState();
}

class _AddPotScreenState extends ConsumerState<AddPotScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  int? _brandId;
  String? _range;
  int? _paintId;

  /// Pots to add, closed and opened.
  int _closed = 1;
  int _opened = 0;

  /// Additions saved since the screen opened.
  int _saved = 0;

  /// The last additions, newest first, shown while nothing is selected.
  final List<_Recent> _recent = [];

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _selectBrand(int id) => setState(() {
    _brandId = id;
    _range = null;
    _paintId = null;
  });

  void _selectRange(String range) => setState(() {
    _range = range;
    _paintId = null;
  });

  void _selectPaint(CatalogEntry entry) {
    // Hide the keyboard so the quantity and buttons are visible.
    _searchFocus.unfocus();
    setState(() => _paintId = entry.paint.id);
  }

  Future<void> _addBrand() async {
    final name = await showTextInputDialog(
      context,
      title: 'Autre marque',
      label: 'Nom de la marque',
      confirmLabel: 'Ajouter',
    );
    if (name == null) return;
    final id = await ref.read(catalogRepositoryProvider).addBrand(name);
    _selectBrand(id);
  }

  Future<void> _addPaint(List<Brand> brands, int? brandId) async {
    final id = await showAddPaintDialog(
      context,
      brands: brands,
      brandId: brandId,
      range: _range,
      code: _search.text.trim(),
    );
    if (id == null) return;
    // The new paint shows up with the next catalogue update; selecting it
    // also switches to its brand and range (see build).
    setState(() => _paintId = id);
  }

  /// Saves the current addition. Returns false when nothing is selected.
  Future<bool> _save(CatalogEntry? selected) async {
    if (selected == null) return false;
    if (_closed + _opened == 0) return false;
    await ref
        .read(stockRepositoryProvider)
        .addPaintPots(selected.paint.id, closed: _closed, opened: _opened);
    _saved++;
    _recent.insert(0, (
      label: selected.label,
      name: selected.shownName,
      color: selected.paint.color,
      pots: _potsText(_closed, _opened),
    ));
    return true;
  }

  /// A consumable (primer, varnish, putty…), named freely: in the stock
  /// with one closed pot.
  Future<void> _addConsumable() async {
    final messenger = ScaffoldMessenger.of(context);
    final input = await showConsumableDialog(context);
    if (input == null) return;
    try {
      await ref
          .read(stockRepositoryProvider)
          .addConsumable(
            input.name,
            closed: input.closed,
            opened: input.opened,
            kind: input.kind,
          );
    } on DuplicateConsumableException catch (e) {
      messenger.showNotice('« ${e.existing.label} » est déjà en stock.');
      return;
    }
    setState(() {
      _saved++;
      _recent.insert(0, (
        label: input.name,
        name: input.kind == ConsumableKind.none
            ? 'consommable'
            : input.kind.lowerLabel,
        color: null,
        pots: _potsText(input.closed, input.opened),
      ));
    });
    messenger.showNotice('${input.name} ajouté au stock.');
  }

  Future<void> _next(CatalogEntry selected) async {
    final messenger = ScaffoldMessenger.of(context);
    final pots = _potsText(_closed, _opened);
    if (!await _save(selected)) return;
    messenger.showNotice('${selected.label} : $pots ajouté(s)');
    setState(() {
      // Keep brand and range for the next addition.
      _brandId = selected.brand.id;
      _range = selected.paint.range;
      _paintId = null;
      _closed = 1;
      _opened = 0;
      _search.clear();
    });
    _searchFocus.requestFocus();
  }

  Future<void> _done(CatalogEntry? selected) async {
    await _save(selected);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final brands = ref.watch(brandsProvider).value ?? const <Brand>[];
    final catalog = ref.watch(catalogProvider).value ?? const [];

    final selected = catalog.where((e) => e.paint.id == _paintId).firstOrNull;
    final brandId = selected?.brand.id ?? _brandId ?? brands.firstOrNull?.id;
    final ranges =
        catalog
            .where((e) => e.brand.id == brandId)
            .map((e) => e.paint.range)
            .toSet()
            .toList()
          ..sort();
    final range =
        selected?.paint.range ??
        (ranges.contains(_range) ? _range : ranges.firstOrNull);
    final results = catalog
        .where(
          (e) =>
              e.brand.id == brandId &&
              e.paint.range == range &&
              e.matches(_search.text),
        )
        .toList();

    final ordinal = _saved == 0 ? '1er' : '${_saved + 1}e';
    final badge = _saved == 0
        ? '$ordinal ajout'
        : '$ordinal ajout · ${plural(_saved, 'déjà enregistré')}';

    return Scaffold(
      // The keyboard covers the bottom instead of squeezing the layout; the
      // results list adds its own bottom padding.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: 'Ajouter un pot', badge: badge),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ReferencePanel(
                        brands: brands,
                        brandId: brandId,
                        ranges: ranges,
                        range: range,
                        results: results,
                        selectedId: selected?.paint.id,
                        search: _search,
                        searchFocus: _searchFocus,
                        onBrand: _selectBrand,
                        onAddBrand: _addBrand,
                        onRange: _selectRange,
                        onSearch: (_) => setState(() {}),
                        onPaint: _selectPaint,
                        onAddPaint: () => _addPaint(brands, brandId),
                      ),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 380,
                      child: _QuantityPanel(
                        selected: selected,
                        recent: _recent,
                        closed: _closed,
                        opened: _opened,
                        onClosed: (v) => setState(() => _closed = v),
                        onOpened: (v) => setState(() => _opened = v),
                        onConsumable: _addConsumable,
                        onDone: () => _done(selected),
                        onNext: selected == null || _closed + _opened == 0
                            ? null
                            : () => _next(selected),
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

const _labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

/// Most pots of one state, as with the former stepper.
const int _maxPots = 99;

/// An addition saved since the screen opened.
typedef _Recent = ({String label, String name, int? color, String pots});

/// "+1 fermé", "+2 fermés, +1 ouvert".
String _potsText(int closed, int opened) => [
  if (closed > 0) '+$closed fermé${closed > 1 ? 's' : ''}',
  if (opened > 0) '+$opened ouvert${opened > 1 ? 's' : ''}',
].join(', ');

/// Left panel: brand, range, reference search and results.
class _ReferencePanel extends StatelessWidget {
  const _ReferencePanel({
    required this.brands,
    required this.brandId,
    required this.ranges,
    required this.range,
    required this.results,
    required this.selectedId,
    required this.search,
    required this.searchFocus,
    required this.onBrand,
    required this.onAddBrand,
    required this.onRange,
    required this.onSearch,
    required this.onPaint,
    required this.onAddPaint,
  });

  final List<Brand> brands;
  final int? brandId;
  final List<String> ranges;
  final String? range;
  final List<CatalogEntry> results;
  final int? selectedId;
  final TextEditingController search;
  final FocusNode searchFocus;
  final ValueChanged<int> onBrand;
  final VoidCallback onAddBrand;
  final ValueChanged<String> onRange;
  final ValueChanged<String> onSearch;
  final ValueChanged<CatalogEntry> onPaint;
  final VoidCallback onAddPaint;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilterGroup(
              title: 'Marque',
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterTabs<int?>(
                      options: [
                        for (final brand in brands)
                          FilterOption(brand.id, brand.name),
                      ],
                      selected: brandId,
                      onSelected: (id) => onBrand(id!),
                    ),
                    const SizedBox(width: NuancierMetrics.gapL),
                    UnderlineButton(
                      label: 'Autre marque',
                      icon: Icons.add,
                      onPressed: onAddBrand,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            if (ranges.isNotEmpty) ...[
              // One tap per range (a brand has a handful of them).
              FilterGroup(
                title: 'Gamme',
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: FilterTabs<String?>(
                    options: [for (final r in ranges) FilterOption(r, r)],
                    selected: range,
                    onSelected: (r) => onRange(r!),
                  ),
                ),
              ),
              const SizedBox(height: NuancierMetrics.gapM),
              TextField(
                controller: search,
                focusNode: searchFocus,
                onChanged: onSearch,
                decoration: const InputDecoration(
                  labelText: 'Référence',
                  hintText: 'Code ou nom',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: keyboard),
                children: [
                  if (ranges.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Aucune référence de cette marque dans le nuancier.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  for (final entry in results)
                    PaintChoiceCard(
                      key: ValueKey(entry.paint.id),
                      entry: entry,
                      selected: entry.paint.id == selectedId,
                      onTap: () => onPaint(entry),
                    ),
                  if (ranges.isNotEmpty && results.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Aucune référence ne correspond.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: UnderlineButton(
                      label: 'Référence absente ? L’ajouter au nuancier',
                      icon: Icons.add,
                      onPressed: onAddPaint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Right panel: selected paint, pots to add (closed, opened), "Ajouter un
/// consommable", and the "Terminé" / "Suivant" buttons.
class _QuantityPanel extends StatelessWidget {
  const _QuantityPanel({
    required this.selected,
    required this.recent,
    required this.closed,
    required this.opened,
    required this.onClosed,
    required this.onOpened,
    required this.onConsumable,
    required this.onDone,
    required this.onNext,
  });

  final CatalogEntry? selected;
  final List<_Recent> recent;
  final int closed;
  final int opened;
  final ValueChanged<int> onClosed;
  final ValueChanged<int> onOpened;
  final VoidCallback onConsumable;
  final VoidCallback onDone;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final entry = selected;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (entry == null) ...[
              const Text(
                'Choisissez une référence à gauche.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: UnderlineButton(
                  label: 'Ajouter un consommable',
                  icon: Icons.inventory_2_outlined,
                  onPressed: onConsumable,
                ),
              ),
              if (recent.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  recent.length == 1
                      ? '1 ajout depuis l’ouverture'
                      : '${recent.length} ajouts depuis l’ouverture',
                  style: _labelStyle,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: [
                      for (final r in recent)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              r.color == null
                                  ? const Icon(
                                      Icons.inventory_2_outlined,
                                      color: AppColors.textSecondary,
                                    )
                                  : ColorTile(color: Color(r.color!)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: r.label,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      TextSpan(
                                        text: '  ${r.name}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                r.pots,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ] else ...[
              // The chosen paint, as a card: its status is what is already
              // in stock.
              PaintCard(
                paintColor: Color(entry.paint.color),
                brand: entry.brand.name,
                code: entry.paint.code,
                name: joinShown([entry.shownName, entry.paint.range], ' · '),
                statusTone: stockTone(entry.stock),
                statusLabel: stockText(entry.stock),
              ),
              const SizedBox(height: NuancierMetrics.gapL),
              for (final (label, value, onChanged, kind) in [
                ('Pots fermés à ajouter', closed, onClosed, 'fermé'),
                ('Pots ouverts à ajouter', opened, onOpened, 'ouvert'),
              ]) ...[
                Row(
                  children: [
                    Expanded(child: Text(label, style: _labelStyle)),
                    NuancierCounter(
                      value: value,
                      onDecrement: value > 0
                          ? () => onChanged(value - 1)
                          : null,
                      onIncrement: value < _maxPots
                          ? () => onChanged(value + 1)
                          : null,
                      decrementLabel: 'Retirer un pot $kind',
                      incrementLabel: 'Ajouter un pot $kind',
                    ),
                  ],
                ),
                const SizedBox(height: NuancierMetrics.gapM),
              ],
            ],
            if (entry != null || recent.isEmpty) const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                UnderlineButton(label: 'Terminé', onPressed: onDone),
                const SizedBox(width: NuancierMetrics.gapL),
                Expanded(
                  child: SwatchButton(label: 'Suivant', onPressed: onNext),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
