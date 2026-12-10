import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import 'catalog_repository.dart';
import '../../core/utils/paint_name.dart';

/// Opens the "add a reference to the catalogue" dialog, for a paint Eric
/// cannot find. Returns the new paint's id, or null if cancelled.
Future<int?> showAddPaintDialog(
  BuildContext context, {
  required List<Brand> brands,
  int? brandId,
  String? range,
  String? code,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _PaintDialog(
      brands: brands,
      brandId: brandId ?? brands.first.id,
      range: range ?? '',
      code: code ?? '',
    ),
  );
}

/// Opens the same dialog to correct or delete an existing reference.
Future<void> showEditPaintDialog(
  BuildContext context, {
  required List<Brand> brands,
  required CatalogEntry entry,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PaintDialog(
      brands: brands,
      brandId: entry.brand.id,
      range: entry.paint.range,
      code: entry.paint.code,
      editing: entry,
    ),
  );
}

/// Value of the "+ Nouvelle gamme" entry in the range list.
const _newRangeValue = '\u0000new';

/// Quick picks for the preview colour; any other one can be typed as hex.
const _presetColors = [
  0xFF1A1A1A, 0xFF4A4E52, 0xFF8A8D90, 0xFFC9CACB, 0xFFF5F5F2, 0xFFB8BABC, //
  0xFFA8261F, 0xFFD2691E, 0xFFE6C230, 0xFFC8AE84, 0xFFB08A4E, 0xFF6B3A2A, //
  0xFF3F4A34, 0xFF5A5A3C, 0xFF4F7A3A, 0xFF2D4A86, 0xFF6F8FB0, 0xFF5B4A7A, //
];

class _PaintDialog extends ConsumerStatefulWidget {
  const _PaintDialog({
    required this.brands,
    required this.brandId,
    required this.range,
    required this.code,
    this.editing,
  });

  final List<Brand> brands;
  final int brandId;
  final String range;
  final String code;

  /// Reference being corrected; null when adding a new one.
  final CatalogEntry? editing;

  @override
  ConsumerState<_PaintDialog> createState() => _PaintDialogState();
}

class _PaintDialogState extends ConsumerState<_PaintDialog> {
  late int _brandId = widget.brandId;

  /// Text of a new range, typed when "+ Nouvelle gamme" is chosen.
  late final _range = TextEditingController(text: widget.range);

  /// Range picked in the list of the brand's existing ranges.
  String? _rangeChoice;
  bool _newRange = false;
  late final _code = TextEditingController(text: widget.code);
  late final _name = TextEditingController(
    text: widget.editing?.paint.name ?? '',
  );
  final _hex = TextEditingController();
  late int _color = widget.editing?.paint.color ?? _presetColors.first;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ranges = _rangesOf(_brandId);
    if (ranges.contains(widget.range)) {
      _rangeChoice = widget.range;
      _range.clear();
    } else if (widget.range.trim().isNotEmpty) {
      _newRange = true;
    }
    _hex.text = _hexOf(_color);
  }

  @override
  void dispose() {
    _range.dispose();
    _code.dispose();
    _name.dispose();
    _hex.dispose();
    super.dispose();
  }

  /// Existing ranges of a brand, from the catalogue.
  List<String> _rangesOf(int brandId) {
    final catalog = ref.read(catalogProvider).value ?? const [];
    return catalog
        .where((e) => e.brand.id == brandId)
        .map((e) => e.paint.range)
        .toSet()
        .toList()
      ..sort();
  }

  /// Range currently chosen: picked in the list, or typed as a new one.
  ({List<String> ranges, bool isNew, String range}) _rangeState() {
    final ranges = _rangesOf(_brandId);
    if (_newRange || ranges.isEmpty) {
      return (ranges: ranges, isNew: true, range: _range.text);
    }
    final choice = ranges.contains(_rangeChoice) ? _rangeChoice! : ranges.first;
    return (ranges: ranges, isNew: false, range: choice);
  }

  void _selectBrand(int id) => setState(() {
    _brandId = id;
    _rangeChoice = null;
    _newRange = false;
    _range.clear();
  });

  static String _hexOf(int color) =>
      (color & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  void _pickPreset(int color) {
    setState(() => _color = color);
    _hex.text = _hexOf(color);
  }

  void _onHexChanged(String text) {
    final cleaned = text.replaceAll('#', '').trim();
    if (cleaned.length != 6) return;
    final value = int.tryParse(cleaned, radix: 16);
    if (value != null) setState(() => _color = 0xFF000000 | value);
  }

  Future<void> _submit() async {
    final range = _rangeState().range;
    if (range.trim().isEmpty ||
        _code.text.trim().isEmpty ||
        _name.text.trim().isEmpty) {
      setState(() => _error = 'La gamme, le code et le nom sont nécessaires.');
      return;
    }
    final repo = ref.read(catalogRepositoryProvider);
    try {
      final editing = widget.editing;
      if (editing == null) {
        final id = await repo.addPaint(
          brandId: _brandId,
          range: range,
          code: _code.text,
          name: _name.text,
          color: _color,
        );
        if (mounted) Navigator.pop(context, id);
      } else {
        await repo.updatePaint(
          id: editing.paint.id,
          brandId: _brandId,
          range: range,
          code: _code.text,
          name: _name.text,
          color: _color,
        );
        if (mounted) Navigator.pop(context);
      }
    } on DuplicatePaintException catch (e) {
      setState(
        () => _error =
            'Cette référence existe déjà dans le catalogue '
            '(${joinShown([e.existing.code, paintNameAfterCode(e.existing.code, e.existing.name)])}).',
      );
    }
  }

  Future<void> _delete(CatalogEntry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    final stockNote = entry.stock == null
        ? ''
        : ' Elle sera aussi retirée de votre stock.';
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la référence ?'),
        content: Text(
          '${entry.labelWithName} sera supprimée du catalogue.'
          '$stockNote',
        ),
        actions: [
          UnderlineButton(
            label: 'Annuler',
            onPressed: () => Navigator.pop(context, false),
          ),
          SwatchButton(
            label: 'Supprimer',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await ref.read(catalogRepositoryProvider).deletePaint(entry.paint.id);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showNotice('${entry.label} supprimée du catalogue');
    } on PaintInUseException {
      setState(
        () => _error =
            'Cette référence est utilisée dans la palette d’une maquette : '
            'changez d’abord la peinture de cette pastille.',
      );
    }
  }

  /// List of the brand's ranges with a "+ Nouvelle gamme" entry, or a text
  /// field when typing a new range.
  Widget _rangeField() {
    final state = _rangeState();
    if (state.isNew) {
      return TextField(
        controller: _range,
        autofocus: state.ranges.isNotEmpty,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Nouvelle gamme',
          hintText: 'Model Color, Acrylic Mini…',
          suffixIcon: state.ranges.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Choisir dans la liste',
                  icon: const Icon(Icons.list),
                  onPressed: () => setState(() {
                    _newRange = false;
                    _range.clear();
                  }),
                ),
        ),
      );
    }
    return DropdownButtonFormField<String>(
      // A new key resets the field when the brand changes.
      key: ValueKey((_brandId, state.range)),
      initialValue: state.range,
      // Long range names are cut with "…" instead of overflowing.
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Gamme'),
      items: [
        for (final r in state.ranges)
          DropdownMenuItem(value: r, child: Text(r)),
        const DropdownMenuItem(
          value: _newRangeValue,
          child: Text(
            '+ Nouvelle gamme',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
      onChanged: (value) => setState(() {
        if (value == _newRangeValue) {
          _newRange = true;
        } else {
          _rangeChoice = value;
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the catalogue changes (ranges of the brand).
    ref.watch(catalogProvider);
    final editing = widget.editing;
    return AlertDialog(
      title: Text(
        editing == null ? 'Ajouter au catalogue' : 'Modifier la référence',
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _brandId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Marque'),
                      items: [
                        for (final brand in widget.brands)
                          DropdownMenuItem(
                            value: brand.id,
                            child: Text(brand.name),
                          ),
                      ],
                      onChanged: (id) => _selectBrand(id!),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: _rangeField()),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 160,
                    child: TextField(
                      controller: _code,
                      // Codes are saved in upper case anyway.
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'Code'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nom'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Teinte (aperçu)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: NuancierMetrics.gapS),
              Wrap(
                children: [
                  for (final color in _presetColors)
                    Semantics(
                      button: true,
                      selected: color == _color,
                      label: '#${_hexOf(color)}',
                      child: InkWell(
                        onTap: () => _pickPreset(color),
                        borderRadius: BorderRadius.circular(
                          NuancierMetrics.radius,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(NuancierMetrics.gapXs),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Color(color),
                              borderRadius: BorderRadius.circular(
                                NuancierMetrics.radius,
                              ),
                              border: Border.all(
                                color: color == _color
                                    ? context.nuancier.ink
                                    : context.nuancier.outline,
                                width: color == _color ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ColorTile(color: Color(_color), size: 44),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 180,
                    child: TextField(
                      controller: _hex,
                      onChanged: _onHexChanged,
                      decoration: const InputDecoration(
                        labelText: 'Code couleur',
                        prefixText: '#',
                      ),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.missingText),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (editing != null)
          UnderlineButton(
            label: 'Supprimer',
            destructive: true,
            onPressed: () => _delete(editing),
          ),
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(
          label: editing == null ? 'Ajouter' : 'Enregistrer',
          onPressed: _submit,
        ),
      ],
    );
  }
}
