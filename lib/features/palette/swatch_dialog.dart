import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show PaletteSwatch;
import '../../core/theme/app_colors.dart';
import '../../core/utils/text_search.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../catalog/add_paint_dialog.dart';
import '../catalog/catalog_repository.dart';

/// What the swatch dialog returns: the colour as the manual prints it, or a
/// request to delete it.
typedef SwatchEdit = ({
  String code,
  int? manualPaintId,
  String? scheme,
  bool delete,
});

/// Opens the dialog to add a colour of the manual to the palette, or to
/// correct [swatch]. Returns null if cancelled.
Future<SwatchEdit?> showSwatchDialog(
  BuildContext context, {
  required List<String> schemes,
  String? defaultScheme,
  PaletteSwatch? swatch,
}) {
  return showDialog<SwatchEdit>(
    context: context,
    builder: (_) => _SwatchDialog(
      schemes: schemes,
      scheme: swatch == null ? defaultScheme : swatch.scheme,
      swatch: swatch,
    ),
  );
}

/// Value of [_SwatchDialogState._pick] for "keep the code only".
const _codeOnly = -1;

class _SwatchDialog extends ConsumerStatefulWidget {
  const _SwatchDialog({
    required this.schemes,
    required this.scheme,
    this.swatch,
  });

  final List<String> schemes;
  final String? scheme;
  final PaletteSwatch? swatch;

  @override
  ConsumerState<_SwatchDialog> createState() => _SwatchDialogState();
}

class _SwatchDialogState extends ConsumerState<_SwatchDialog> {
  late final _code = TextEditingController(text: widget.swatch?.manualCode);
  late String? _scheme = widget.scheme;
  late final List<String> _schemes = [...widget.schemes];

  /// Paint Eric tapped, [_codeOnly], or null to let the code decide.
  late int? _pick = widget.swatch == null
      ? null
      : widget.swatch!.manualPaintId ?? _codeOnly;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// Catalogue paints for the typed code: same code first, then the other
  /// paints whose code or name contains it.
  List<CatalogEntry> _candidates(List<CatalogEntry> catalog) {
    final query = _code.text.trim();
    if (query.isEmpty) return const [];
    final key = searchKey(query);
    final exact = [
      for (final e in catalog)
        if (searchKey(e.paint.code) == key) e,
    ];
    final others = [
      for (final e in catalog)
        if (!exact.contains(e) && e.matches(query)) e,
    ];
    return [...exact, ...others.take(6 - exact.length.clamp(0, 6))];
  }

  /// Paint the manual calls for, as currently selected.
  CatalogEntry? _selected(List<CatalogEntry> candidates) {
    if (_pick == _codeOnly) return null;
    final picked = candidates.where((e) => e.paint.id == _pick).firstOrNull;
    if (picked != null) return picked;
    final key = searchKey(_code.text);
    final exact = candidates.where((e) => searchKey(e.paint.code) == key);
    return exact.length == 1 ? exact.single : null;
  }

  Future<void> _addPaint() async {
    final brands = ref.read(brandsProvider).value ?? const [];
    if (brands.isEmpty) return;
    final id = await showAddPaintDialog(
      context,
      brands: brands,
      code: _code.text.trim(),
    );
    if (id == null || !mounted) return;
    final catalog = await ref
        .read(catalogRepositoryProvider)
        .watchCatalog()
        .first;
    final entry = catalog.where((e) => e.paint.id == id).firstOrNull;
    setState(() {
      if (entry != null) _code.text = entry.paint.code;
      _pick = id;
    });
  }

  Future<void> _otherScheme() async {
    final name = await showTextInputDialog(
      context,
      title: 'Autre schéma',
      label: 'Lettre ou nom du schéma (ex. D)',
      confirmLabel: 'Choisir',
    );
    if (name == null) return;
    final scheme = name.toUpperCase();
    setState(() {
      if (!_schemes.contains(scheme)) _schemes.add(scheme);
      _scheme = scheme;
    });
  }

  void _save(CatalogEntry? selected) {
    final code = selected?.paint.code ?? _code.text.trim();
    if (code.isEmpty) return;
    Navigator.pop<SwatchEdit>(context, (
      code: code,
      manualPaintId: selected?.paint.id,
      scheme: _scheme,
      delete: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider).value ?? const [];
    final candidates = _candidates(catalog);
    final selected = _selected(candidates);
    final typed = _code.text.trim().isNotEmpty;
    final editing = widget.swatch;

    return AlertDialog(
      title: Text(
        editing == null ? 'Nouvelle couleur' : 'Couleur n° ${editing.number}',
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _code,
                autofocus: editing == null,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Code de la notice',
                  hintText: 'ex. XF-62, 70.950, H12',
                ),
                onChanged: (_) => setState(() {
                  if (_pick == _codeOnly) _pick = null;
                }),
                onSubmitted: (_) => _save(selected),
              ),
              const SizedBox(height: 16),
              if (typed) ...[
                const Text('Peinture de la notice', style: _labelStyle),
                const SizedBox(height: 8),
                for (final entry in candidates)
                  _CandidateTile(
                    color: Color(entry.paint.color),
                    title: '${entry.label}  ${entry.paint.name}',
                    subtitle: entry.paint.range,
                    selected: entry.paint.id == selected?.paint.id,
                    onTap: () => setState(() => _pick = entry.paint.id),
                  ),
                _CandidateTile(
                  title: 'Code seul : ${_code.text.trim().toUpperCase()}',
                  subtitle: candidates.isEmpty
                      ? 'Aucune peinture de ce code dans le catalogue'
                      : 'Sans peinture du catalogue',
                  selected: selected == null,
                  onTap: () => setState(() => _pick = _codeOnly),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _addPaint,
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'Référence absente ? L’ajouter au catalogue',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const Text('Schéma de décoration', style: _labelStyle),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  PillButton(
                    label: 'Tous les schémas',
                    selected: _scheme == null,
                    onTap: () => setState(() => _scheme = null),
                  ),
                  for (final s in _schemes)
                    PillButton(
                      label: s,
                      selected: _scheme == s,
                      onTap: () => setState(() => _scheme = s),
                    ),
                  PillButton(
                    label: '+ Autre',
                    dashed: true,
                    onTap: _otherScheme,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (editing != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.missingText),
            onPressed: () => Navigator.pop<SwatchEdit>(context, (
              code: editing.manualCode,
              manualPaintId: editing.manualPaintId,
              scheme: editing.scheme,
              delete: true,
            )),
            child: const Text('Supprimer la couleur'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: typed ? () => _save(selected) : null,
          child: Text(editing == null ? 'Ajouter' : 'Enregistrer'),
        ),
      ],
    );
  }
}

const _labelStyle = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w500,
  color: AppColors.text,
);

/// One choice of the "Peinture de la notice" list.
class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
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
                if (color != null)
                  ColorTile(color: color!)
                else
                  const SizedBox(
                    width: 32,
                    child: Icon(Icons.tag, color: AppColors.textSecondary),
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: AppColors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
