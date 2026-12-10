import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show Brand, MatchConfidence, MatchSource;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/pill_button.dart';
import 'add_paint_dialog.dart';
import 'catalog_repository.dart';
import 'match_repository.dart';
import 'paint_tile.dart';
import '../stock/pot_count.dart';
import '../../core/utils/paint_name.dart';

/// Opens a catalogue paint: its matches with other paints, which Eric can
/// add, change or forget, and access to the reference itself.
Future<void> showPaintMatchesDialog(
  BuildContext context, {
  required CatalogEntry entry,
  required List<Brand> brands,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        _PaintMatchesDialog(paintId: entry.paint.id, brands: brands),
  );
}

class _PaintMatchesDialog extends ConsumerStatefulWidget {
  const _PaintMatchesDialog({required this.paintId, required this.brands});

  final int paintId;
  final List<Brand> brands;

  @override
  ConsumerState<_PaintMatchesDialog> createState() =>
      _PaintMatchesDialogState();
}

class _PaintMatchesDialogState extends ConsumerState<_PaintMatchesDialog> {
  final _search = TextEditingController();
  bool _ownedOnly = false;

  /// Other paint of the match being added or changed.
  int? _selectedId;
  MatchConfidence? _confidence;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(CatalogEntry other, List<Equivalent> equivalents) {
    final existing = equivalents
        .where((e) => e.paintId == other.paint.id)
        .firstOrNull;
    setState(() {
      _selectedId = other.paint.id;
      _confidence = existing?.confidence;
    });
  }

  void _clearSelection() => setState(() {
    _selectedId = null;
    _confidence = null;
  });

  Future<void> _save(CatalogEntry paint, CatalogEntry other) async {
    await ref
        .read(matchRepositoryProvider)
        .savePersonal(paint.paint.id, other.paint.id, _confidence!);
    if (!mounted) return;
    _clearSelection();
    _search.clear();
  }

  Future<void> _forget(CatalogEntry paint, CatalogEntry other) async {
    await ref
        .read(matchRepositoryProvider)
        .deletePersonal(paint.paint.id, other.paint.id);
    if (mounted) _clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider).value;
    final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
    final byId = {
      for (final e in catalog ?? const <CatalogEntry>[]) e.paint.id: e,
    };
    final paint = byId[widget.paintId];
    if (catalog != null && paint == null) {
      // The reference was deleted from "Modifier la référence".
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
    if (paint == null) return const SizedBox();

    final equivalents = matches.of(paint.paint.id);
    final selected = byId[_selectedId];
    final existing = equivalents
        .where((e) => e.paintId == _selectedId)
        .firstOrNull;
    final query = _search.text.trim();
    final results = [
      for (final e in catalog!)
        if (e.paint.id != paint.paint.id &&
            (!_ownedOnly || hasPot(e.stock)) &&
            e.matches(query))
          e,
    ];
    // An equivalent is nearly always sought in another brand: those come
    // first, owned paints first within each (stable sort keeps the order).
    int rank(CatalogEntry e) =>
        (e.brand.id == paint.brand.id ? 2 : 0) + (hasPot(e.stock) ? 0 : 1);
    mergeSort(results, compare: (a, b) => rank(a).compareTo(rank(b)));

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 1040,
        height: 700,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(paint),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        SectionTitle('Correspondances (${equivalents.length})'),
                        if (equivalents.isEmpty)
                          const PickerHint(
                            'Aucune correspondance pour l’instant. Cherchez à '
                            'droite la peinture équivalente, puis choisissez '
                            'le niveau : exacte, proche ou approchante.',
                          ),
                        for (final e in equivalents)
                          if (byId[e.paintId] case final other?)
                            PaintChoiceCard(
                              entry: other,
                              selected: other.paint.id == _selectedId,
                              onTap: () => _select(other, equivalents),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ConfidenceChip(e.confidence),
                                  const SizedBox(width: NuancierMetrics.gapS),
                                  Text(
                                    e.source.label,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: context.nuancier.mutedText,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: _searchPanel(results, equivalents)),
                ],
              ),
            ),
            const Divider(height: 1),
            _footer(paint, selected, existing),
          ],
        ),
      ),
    );
  }

  Widget _header(CatalogEntry paint) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
      child: Row(
        children: [
          ColorTile(color: Color(paint.paint.color), size: 44),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  joinShown([paint.label, paint.shownName], '  '),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  '${paint.paint.range} · ${ownedText(paint)}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          UnderlineButton(
            label: 'Modifier la référence',
            icon: Icons.edit_outlined,
            onPressed: () => showEditPaintDialog(
              context,
              brands: widget.brands,
              entry: paint,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            tooltip: 'Fermer',
          ),
        ],
      ),
    );
  }

  Widget _searchPanel(
    List<CatalogEntry> results,
    List<Equivalent> equivalents,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Ajouter une correspondance'),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Marque, code ou nom (70.887, olive…)',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              PillButton(
                label: 'En stock',
                selected: _ownedOnly,
                onTap: () => setState(() => _ownedOnly = !_ownedOnly),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: results.isEmpty
                ? const PickerHint('Aucune référence ne correspond.')
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, i) => PaintChoiceCard(
                      entry: results[i],
                      selected: results[i].paint.id == _selectedId,
                      onTap: () => _select(results[i], equivalents),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _footer(
    CatalogEntry paint,
    CatalogEntry? selected,
    Equivalent? existing,
  ) {
    if (selected == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Touchez une peinture pour enregistrer ou modifier sa '
                'correspondance.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            UnderlineButton(
              label: 'Fermer',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
    }

    final personal = existing?.source == MatchSource.personal;
    final unchanged = personal && existing!.confidence == _confidence;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MatchConfidencePanel(
            title: '${paint.label} ↔ ${selected.labelWithName}',
            value: _confidence,
            onChanged: (c) => setState(() => _confidence = c),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  existing == null
                      ? 'Nouvelle correspondance : choisissez son niveau.'
                      : personal
                      ? 'Correspondance enregistrée par vous.'
                      : 'Correspondance ${existing.source.label} : la vôtre '
                            'la complétera.',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              if (personal)
                UnderlineButton(
                  label: 'Oublier',
                  destructive: true,
                  onPressed: () => _forget(paint, selected),
                ),
              const SizedBox(width: NuancierMetrics.gapS),
              UnderlineButton(label: 'Annuler', onPressed: _clearSelection),
              const SizedBox(width: NuancierMetrics.gapM),
              SwatchButton(
                label: 'Enregistrer la correspondance',
                onPressed: _confidence == null || unchanged
                    ? null
                    : () => _save(paint, selected),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
