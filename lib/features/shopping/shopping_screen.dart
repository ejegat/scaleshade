import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/database/app_database.dart' show Brand, Kit, ShoppingItem;
import '../../core/export/share_file.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/count_stepper.dart';
import '../../core/widgets/section_page.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../catalog/paint_tile.dart' show ConfidenceChip;
import '../kits/kit_repository.dart';
import 'shopping_list.dart';
import 'shopping_pdf.dart';
import 'shopping_repository.dart';

/// Opens the shopping list over the current screen (from the Reprise).
Future<void> openShoppingList(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          const Scaffold(body: SafeArea(child: ShoppingScreen(withBack: true))),
    ),
  );
}

/// Screen 11: the shopping list by brand, with where each line comes from,
/// the number of pots, "Je ne trouve pas" and the sharing to the phone.
class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key, this.withBack = false});

  /// Opened over another screen: a back button before the title.
  final bool withBack;

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  /// The line whose "Je ne trouve pas" panel is open.
  int? _notFoundId;

  ShoppingRepository get _repo => ref.read(shoppingRepositoryProvider);

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _remove(ShoppingLine line) async {
    if (_notFoundId == line.item.id) setState(() => _notFoundId = null);
    await _repo.remove(line.item.id);
    _snack(
      '${line.entry.label} retirée de la liste.',
      action: SnackBarAction(
        label: 'Annuler',
        onPressed: () => _repo.restore(line.item),
      ),
    );
  }

  Future<void> _add(List<CatalogEntry> catalog) async {
    final entry = await showDialog<CatalogEntry>(
      context: context,
      builder: (_) => _AddDialog(catalog: catalog),
    );
    if (entry == null) return;
    await _repo.addByHand(entry.paint.id);
    _snack('${entry.label} ajoutée à la liste.');
  }

  Future<void> _share(
    List<BrandLines> groups,
    List<CatalogEntry> catalog,
    MatchIndex matches,
  ) async {
    final format = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Partager la liste'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'pdf'),
            child: const ListTile(
              leading: Icon(Icons.picture_as_pdf_outlined),
              title: Text('PDF'),
              subtitle: Text('Se lit partout sur le téléphone'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'md'),
            child: const ListTile(
              leading: Icon(Icons.notes),
              title: Text('Markdown'),
              subtitle: Text('Texte simple, pour une appli de notes'),
            ),
          ),
        ],
      ),
    );
    if (format == null) return;
    // On the phone: the other brands, a match or a close shade for each.
    List<Alternative> alternatives(ShoppingLine line) => alternativesFor(
      line.entry,
      catalog: catalog,
      matches: matches,
      nearPerBrand: 1,
    ).take(4).toList();
    final now = DateTime.now();
    final date = now.toIso8601String().substring(0, 10);
    try {
      if (format == 'pdf') {
        Future<pw.Font> font(String name) async =>
            pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
        await shareFile(
          fileName: 'liste-achats-scaleshade-$date.pdf',
          bytes: await shoppingPdf(
            groups: groups,
            alternatives: alternatives,
            date: now,
            regular: await font('Inter-400'),
            bold: await font('Inter-600'),
          ),
          mimeType: 'application/pdf',
          subject: 'Liste d’achats ScaleShade',
        );
      } else {
        await shareFile(
          fileName: 'liste-achats-scaleshade-$date.md',
          bytes: Uint8List.fromList(
            utf8.encode(shoppingMarkdown(groups, alternatives, now)),
          ),
          mimeType: 'text/markdown',
          subject: 'Liste d’achats ScaleShade',
        );
      }
    } catch (e) {
      if (mounted) _snack('Le partage a échoué : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(shoppingItemsProvider);
    final catalog = ref.watch(catalogProvider).value ?? const [];
    final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
    final kits = ref.watch(kitsProvider).value ?? const <Kit>[];
    final lines = shoppingLines(
      items.value ?? const <ShoppingItem>[],
      {for (final e in catalog) e.paint.id: e},
      {for (final k in kits) k.id: k},
    );
    final groups = byBrand(lines);
    final pots = lines.fold(0, (sum, l) => sum + l.item.potCount);
    final notFound = lines.where((l) => l.item.id == _notFoundId).firstOrNull;

    return SectionPage(
      leading: widget.withBack
          ? IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Retour',
            )
          : null,
      title: 'Liste d’achats',
      subtitle: lines.isEmpty
          ? null
          : '${plural(pots, 'pot')} · ${plural(groups.length, 'marque')}',
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OutlinedButton.icon(
            onPressed: catalog.isEmpty ? null : () => _add(catalog),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter'),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: lines.isEmpty
                ? null
                : () => _share(groups, catalog, matches),
            icon: const Icon(Icons.ios_share),
            label: const Text('Partager (PDF ou Markdown)'),
          ),
        ],
      ),
      child: switch (items) {
        AsyncValue(hasValue: false) => const Center(
          child: CircularProgressIndicator(),
        ),
        _ when lines.isEmpty => const Center(
          child: Text(
            'Rien à acheter pour l’instant.\n'
            'Les couleurs manquantes s’ajoutent depuis la palette d’une '
            'maquette, « Lancer la maquette » ou « Racheter ? ».',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        _ => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Card(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  children: [
                    for (final g in groups) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 4),
                        child: Text(
                          g.brand.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final line in g.lines)
                        _LineRow(
                          line: line,
                          selected: line.item.id == _notFoundId,
                          onPots: (n) => _repo.setPotCount(line.item.id, n),
                          onNotFound: () => setState(
                            () => _notFoundId = _notFoundId == line.item.id
                                ? null
                                : line.item.id,
                          ),
                          onRemove: () => _remove(line),
                        ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Une ligne disparaît quand sa référence, ou l’équivalent '
                      'choisi, entre en stock.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (notFound != null) ...[
              const SizedBox(width: 24),
              SizedBox(
                width: 380,
                child: _NotFoundPanel(
                  key: ValueKey(notFound.item.id),
                  line: notFound,
                  catalog: catalog,
                  matches: matches,
                  onClose: () => setState(() => _notFoundId = null),
                  onChoose: (entry) async {
                    setState(() => _notFoundId = null);
                    await _repo.replacePaint(notFound.item, entry.paint.id);
                    _snack(
                      '${notFound.entry.label} remplacée par ${entry.label}.',
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      },
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.line,
    required this.selected,
    required this.onPots,
    required this.onNotFound,
    required this.onRemove,
  });

  final ShoppingLine line;
  final bool selected;
  final ValueChanged<int> onPots;
  final VoidCallback onNotFound;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final paint = line.entry.paint;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFDF4EC) : AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          ColorTile(color: Color(paint.color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: paint.code,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: '  ${paint.name}'),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  line.origin,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CountStepper(
            value: line.item.potCount,
            min: 1,
            onChanged: onPots,
            decreaseLabel: 'Un pot de moins',
            increaseLabel: 'Un pot de plus',
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: onNotFound,
            child: const Text('Je ne trouve pas'),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close),
            tooltip: 'Retirer de la liste',
          ),
        ],
      ),
    );
  }
}

/// "Je ne trouve pas": the brands the shop sells, then the paints to buy
/// instead in those brands; "Choisir" replaces the line.
class _NotFoundPanel extends StatefulWidget {
  const _NotFoundPanel({
    super.key,
    required this.line,
    required this.catalog,
    required this.matches,
    required this.onClose,
    required this.onChoose,
  });

  final ShoppingLine line;
  final List<CatalogEntry> catalog;
  final MatchIndex matches;
  final VoidCallback onClose;
  final ValueChanged<CatalogEntry> onChoose;

  @override
  State<_NotFoundPanel> createState() => _NotFoundPanelState();
}

class _NotFoundPanelState extends State<_NotFoundPanel> {
  /// Brands left unticked (the shop does not sell them).
  static final _unticked = <int>{};

  @override
  Widget build(BuildContext context) {
    final wanted = widget.line.entry;
    final brands = <int, Brand>{
      for (final e in widget.catalog)
        if (e.brand.id != wanted.brand.id) e.brand.id: e.brand,
    }.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    final ticked = {
      for (final b in brands)
        if (!_unticked.contains(b.id)) b.id,
    };
    final alternatives = alternativesFor(
      wanted,
      catalog: widget.catalog,
      matches: widget.matches,
      brandIds: ticked,
      nearPerBrand: 3,
    );
    const small = TextStyle(fontSize: 13, color: AppColors.textSecondary);

    return Card(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Je ne trouve pas',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close),
                tooltip: 'Fermer',
              ),
            ],
          ),
          Text('${wanted.label} ${wanted.paint.name}'),
          const SizedBox(height: 16),
          const Text(
            'Marques disponibles sur le site',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          for (final b in brands)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: ticked.contains(b.id),
              onChanged: (v) => setState(() {
                if (v ?? false) {
                  _unticked.remove(b.id);
                } else {
                  _unticked.add(b.id);
                }
              }),
              title: Text(b.name),
            ),
          const SizedBox(height: 12),
          const Text(
            'Correspondances',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          if (alternatives.isEmpty)
            const Text(
              'Rien dans ces marques : ni correspondance enregistrée, ni '
              'teinte voisine.',
              style: small,
            ),
          for (final a in alternatives)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  ColorTile(color: Color(a.entry.paint.color)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.entry.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          a.entry.paint.name,
                          overflow: TextOverflow.ellipsis,
                          style: small,
                        ),
                      ],
                    ),
                  ),
                  if (a.confidence case final confidence?)
                    ConfidenceChip(confidence)
                  else
                    const Text('teinte voisine', style: small),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => widget.onChoose(a.entry),
                    child: const Text('Choisir'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Choisir remplace la ligne de la liste par cette référence. Les '
            'teintes voisines sont indicatives : les couleurs du catalogue '
            'sont des aperçus.',
            style: small,
          ),
        ],
      ),
    );
  }
}

/// "+ Ajouter": a paint of the catalogue, found by its code or name.
class _AddDialog extends StatefulWidget {
  const _AddDialog({required this.catalog});

  final List<CatalogEntry> catalog;

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final found = _query.trim().isEmpty
        ? const <CatalogEntry>[]
        : widget.catalog.where((e) => e.matches(_query)).take(40).toList();
    return AlertDialog(
      title: const Text('Ajouter à la liste'),
      content: SizedBox(
        width: 520,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Code ou nom (XF-64, 70.950, noir…)',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final e in found)
                    ListTile(
                      leading: ColorTile(color: Color(e.paint.color)),
                      title: Text(e.label),
                      subtitle: Text(e.paint.name),
                      trailing: (e.stock?.potCount ?? 0) > 0
                          ? Text(
                              'en stock : ${plural(e.stock!.potCount, 'pot')}',
                            )
                          : null,
                      onTap: () => Navigator.pop(context, e),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}
