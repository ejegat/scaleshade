import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/utils/text_search.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../../core/widgets/paint_card.dart';
import '../catalog/catalog_repository.dart';
import '../stock/stock_repository.dart';
import '../../core/utils/paint_name.dart';

/// A need to add: a catalogue paint ([paintId]) or a consumable ([label]).
typedef NewNeed = ({int? paintId, String? label, String? note});

/// Asks what the kit needs besides its palette: a paint of the catalogue,
/// or a consumable of the stock or named here, with a note. Null when
/// cancelled. The shopping list reuses it for a free article, with its own
/// [title], [help] and [noteHint].
Future<NewNeed?> showAddNeedDialog(
  BuildContext context, {
  String title = 'Ajouter un besoin',
  String help =
      'Ce que la notice ne donne pas : apprêt, vernis, mastic, une teinte '
      'ajoutée…',
  String noteHint = 'vernis final, 2 couches…',
}) => showDialog<NewNeed>(
  context: context,
  builder: (_) => _AddNeedDialog(title: title, help: help, noteHint: noteHint),
);

enum _Kind { paint, consumable }

class _AddNeedDialog extends ConsumerStatefulWidget {
  const _AddNeedDialog({
    required this.title,
    required this.help,
    required this.noteHint,
  });

  final String title;
  final String help;
  final String noteHint;

  @override
  ConsumerState<_AddNeedDialog> createState() => _AddNeedDialogState();
}

class _AddNeedDialogState extends ConsumerState<_AddNeedDialog> {
  var _kind = _Kind.paint;
  final _search = TextEditingController();
  final _name = TextEditingController();
  final _note = TextEditingController();
  int? _paintId;

  /// A consumable of the stock chosen in the list.
  String? _consumable;

  /// Results shown at most: the search narrows them.
  static const _maxResults = 40;

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  String? get _label {
    final typed = _name.text.trim();
    return typed.isNotEmpty ? typed : _consumable;
  }

  NewNeed? get _result => switch (_kind) {
    _Kind.paint when _paintId != null => (
      paintId: _paintId,
      label: null,
      note: _note.text,
    ),
    _Kind.consumable when _label != null => (
      paintId: null,
      label: _label,
      note: _note.text,
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider).value ?? const <CatalogEntry>[];
    final stock = ref.watch(stockProvider).value ?? const <StockLine>[];
    final result = _result;
    final text = Theme.of(context).textTheme;
    final muted = context.nuancier.mutedText;
    // Two columns, so the results keep room above the keyboard: the search
    // and its results on the left, the kind and the note on the right.
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 880,
        height: 480,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: switch (_kind) {
                _Kind.paint => _paints(catalog),
                _Kind.consumable => _consumables(stock),
              },
            ),
            const SizedBox(width: NuancierMetrics.gapL * 1.5),
            SizedBox(
              width: 280,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilterGroup(
                      title: 'Sorte',
                      child: FilterTabs<_Kind>(
                        options: const [
                          FilterOption(_Kind.paint, 'Peinture'),
                          FilterOption(_Kind.consumable, 'Consommable'),
                        ],
                        selected: _kind,
                        onSelected: (k) => setState(() => _kind = k),
                      ),
                    ),
                    const SizedBox(height: NuancierMetrics.gapL),
                    TextField(
                      controller: _note,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Note (facultative)',
                        hintText: widget.noteHint,
                      ),
                    ),
                    const SizedBox(height: NuancierMetrics.gapL),
                    Text(
                      widget.help,
                      style: text.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(
          label: 'Ajouter',
          icon: Icons.add,
          // Read when pressed: the note is typed without rebuilding.
          onPressed: result == null
              ? null
              : () => Navigator.pop(context, _result),
        ),
      ],
    );
  }

  Widget _paints(List<CatalogEntry> catalog) {
    final query = _search.text.trim();
    final results = [
      if (query.isNotEmpty)
        for (final e in catalog)
          if (e.matches(query)) e,
    ];
    // The exact code first ("X-22" before "X-220").
    final key = searchKey(query);
    results.sort((a, b) {
      final exact = (searchKey(a.paint.code) == key ? 0 : 1).compareTo(
        searchKey(b.paint.code) == key ? 0 : 1,
      );
      return exact != 0 ? exact : compareEntries(a, b);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          autofocus: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Code ou nom (X-22, 70.950, clear…)',
          ),
          onChanged: (_) => setState(() => _paintId = null),
        ),
        const SizedBox(height: NuancierMetrics.gapS),
        Expanded(
          child: results.isEmpty
              ? Center(
                  child: Text(
                    query.isEmpty
                        ? 'Tapez le code ou le nom de la peinture.'
                        : 'Aucune peinture du catalogue ne correspond.',
                    style: TextStyle(color: context.nuancier.mutedText),
                  ),
                )
              : ListView(
                  children: [
                    for (final e in results.take(_maxResults))
                      PaintCard(
                        key: ValueKey(e.paint.id),
                        paintColor: Color(e.paint.color),
                        brand: e.brand.name,
                        code: e.paint.code,
                        name: joinShown([e.shownName, e.paint.range], ' · '),
                        statusTone: stockTone(e.stock),
                        statusLabel: stockText(e.stock),
                        selected: e.paint.id == _paintId,
                        onTap: () {
                          // The keyboard goes: the choice and the buttons
                          // show.
                          FocusScope.of(context).unfocus();
                          setState(() => _paintId = e.paint.id);
                        },
                        dense: true,
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _consumables(List<StockLine> stock) {
    final consumables = [
      for (final line in stock)
        if (line.isConsumable) line,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Nom (apprêt gris Tamiya, vernis mat…)',
          ),
          onChanged: (_) => setState(() => _consumable = null),
        ),
        const SizedBox(height: NuancierMetrics.gapM),
        if (consumables.isNotEmpty)
          Text(
            'Ou un consommable du stock',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: context.nuancier.mutedText),
          ),
        const SizedBox(height: NuancierMetrics.gapS),
        Expanded(
          child: ListView(
            children: [
              for (final line in consumables)
                NuancierTile(
                  selected:
                      _name.text.trim().isEmpty &&
                      line.item.label == _consumable,
                  onTap: () => setState(() {
                    _name.clear();
                    _consumable = line.item.label;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(NuancierMetrics.gapM),
                    child: Row(
                      children: [
                        Expanded(child: Text(line.label)),
                        Text(
                          stockText(line.item),
                          style: TextStyle(color: context.nuancier.mutedText),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
