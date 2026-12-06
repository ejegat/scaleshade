import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/count_stepper.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../catalog/add_paint_dialog.dart';
import '../catalog/catalog_repository.dart';
import 'stock_repository.dart';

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
      name: selected.paint.name,
      color: selected.paint.color,
      pots: _potsText(_closed, _opened),
    ));
    return true;
  }

  /// A consumable (primer, varnish, putty…), named freely: in the stock
  /// with one closed pot.
  Future<void> _addConsumable() async {
    final messenger = ScaffoldMessenger.of(context);
    final name = await showTextInputDialog(
      context,
      title: 'Ajouter un consommable',
      label: 'Nom (apprêt gris Tamiya, vernis mat…)',
      confirmLabel: 'Ajouter',
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await ref.read(stockRepositoryProvider).addConsumable(name, closed: 1);
    } on DuplicateConsumableException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('« ${e.existing.label} » est déjà en stock.')),
      );
      return;
    }
    setState(() {
      _saved++;
      _recent.insert(0, (
        label: name.trim(),
        name: 'consommable',
        color: null,
        pots: _potsText(1, 0),
      ));
    });
    messenger.showSnackBar(
      SnackBar(content: Text('${name.trim()} ajouté au stock.')),
    );
  }

  Future<void> _next(CatalogEntry selected) async {
    final messenger = ScaffoldMessenger.of(context);
    final pots = _potsText(_closed, _opened);
    if (!await _save(selected)) return;
    messenger.showSnackBar(
      SnackBar(content: Text('${selected.label} : $pots ajouté(s)')),
    );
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
            const Text('Marque', style: _labelStyle),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final brand in brands) ...[
                    PillButton(
                      label: brand.name,
                      selected: brand.id == brandId,
                      onTap: () => onBrand(brand.id),
                    ),
                    const SizedBox(width: 10),
                  ],
                  PillButton(
                    label: '+ Autre marque',
                    dashed: true,
                    onTap: onAddBrand,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (ranges.isNotEmpty) ...[
              // One tap per range (a brand has a handful of them).
              Row(
                children: [
                  const Text('Gamme', style: _labelStyle),
                  const SizedBox(width: 14),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final r in ranges) ...[
                            PillButton(
                              label: r,
                              selected: r == range,
                              onTap: () => onRange(r),
                            ),
                            const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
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
                        'Aucune référence de cette marque dans le catalogue.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  for (final entry in results)
                    _ResultTile(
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
                    child: TextButton.icon(
                      onPressed: onAddPaint,
                      icon: const Icon(Icons.add),
                      label: const Text(
                        'Référence absente ? L’ajouter au catalogue',
                      ),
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

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final CatalogEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stock = entry.stock;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFFDF4EC) : const Color(0xFFF7F5F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: selected
              ? const BorderSide(color: AppColors.accent, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                ColorTile(color: Color(entry.paint.color)),
                const SizedBox(width: 14),
                SizedBox(
                  width: 80,
                  child: Text(
                    entry.paint.code,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.paint.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (selected)
                  const Text(
                    'Sélectionnée',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF8A3A12),
                    ),
                  )
                else if (stock != null)
                  Text(
                    'déjà en stock : ${stockText(stock)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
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
              OutlinedButton.icon(
                onPressed: onConsumable,
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('Ajouter un consommable'),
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
              Row(
                children: [
                  ColorTile(color: Color(entry.paint.color), size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.label,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          '${entry.paint.range} · ${entry.paint.name}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              for (final (label, value, onChanged, kind) in [
                ('Pots fermés à ajouter', closed, onClosed, 'fermé'),
                ('Pots ouverts à ajouter', opened, onOpened, 'ouvert'),
              ]) ...[
                Row(
                  children: [
                    Expanded(child: Text(label, style: _labelStyle)),
                    CountStepper(
                      value: value,
                      onChanged: onChanged,
                      decreaseLabel: 'Un pot $kind de moins',
                      increaseLabel: 'Un pot $kind de plus',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Text(
                'En stock : ${stockText(entry.stock)}.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (entry != null || recent.isEmpty) const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDone,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 56),
                      side: const BorderSide(color: AppColors.text),
                    ),
                    child: const Text('Terminé'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 56),
                    ),
                    child: const Text('Suivant'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
