import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/database/app_database.dart' show Brand, Kit;
import '../../core/export/share_file.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_counter.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/section_page.dart';
import '../../core/widgets/status_tag.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../kits/kit_repository.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import '../needs/add_need_dialog.dart';
import '../stock/stock_repository.dart';
import 'purchase_list.dart';
import 'purchase_repository.dart';
import 'shopping_list.dart';
import 'shopping_pdf.dart';

/// Opens the shopping list over the current screen (from the Reprise).
Future<void> openShoppingList(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          const Scaffold(body: SafeArea(child: ShoppingScreen(withBack: true))),
    ),
  );
}

/// The shopping list (brick 8.3): what the kits being prepared or in
/// progress need and the stock lacks, worked out each time, in two
/// sections, « À acheter » and « Commandé ». Free articles are added by
/// hand; "Reçu" puts the pots in the stock.
class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key, this.withBack = false});

  /// Opened over another screen: a back button before the title.
  final bool withBack;

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  /// Only the lines of this kit; null for all.
  int? _kitId;

  /// The line whose "Je ne trouve pas" panel is open (its key).
  String? _notFoundKey;

  PurchaseRepository get _repo => ref.read(purchaseRepositoryProvider);

  void _snack(String text, {VoidCallback? undo}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: undo == null
              ? null
              : SnackBarAction(label: 'Annuler', onPressed: undo),
        ),
      );
  }

  Future<void> _addFree() async {
    final need = await showAddNeedDialog(
      context,
      title: 'Ajouter un article libre',
      help:
          'Un article à acheter pour aucune maquette : un pot à remplacer, '
          'de la colle, un outil… Il quitte la liste quand il entre en stock.',
      noteHint: 'pour le stock, à essayer…',
    );
    if (need == null) return;
    final id = await _repo.addFree(
      paintId: need.paintId,
      label: need.label,
      note: need.note,
    );
    if (id == null && mounted) _snack('Cet article est déjà dans la liste.');
  }

  Future<void> _order(PurchaseLine line) async {
    final before = line.mark;
    final id = await _repo.order(line);
    if (!mounted) return;
    if (_notFoundKey == line.key) setState(() => _notFoundKey = null);
    _snack(
      '${line.title} passe dans « Commandé ».',
      undo: () => before == null ? _repo.remove(id) : _repo.restore(before),
    );
  }

  Future<void> _cancelOrder(PurchaseLine line) async {
    final mark = line.mark!;
    await _repo.cancelOrder(mark);
    if (!mounted) return;
    _snack(
      'Commande de ${line.title} annulée.',
      undo: () => _repo.restore(mark),
    );
  }

  Future<void> _removeFree(PurchaseLine line) async {
    final mark = line.mark!;
    await _repo.remove(mark.id);
    if (!mounted) return;
    _snack(
      '${line.title} retiré de la liste.',
      undo: () => _repo.restore(mark),
    );
  }

  Future<void> _chooseInstead(PurchaseLine line, CatalogEntry entry) async {
    setState(() => _notFoundKey = null);
    await _repo.orderInstead(line, entry.paint.id);
    if (!mounted) return;
    _snack(
      '${entry.label} commandée à la place de ${line.title}. « Annuler la '
      'commande » remet ${line.title} à acheter.',
    );
  }

  Future<void> _receive(PurchaseLine line) async {
    final pots = await showDialog<int>(
      context: context,
      builder: (_) => _ReceiveDialog(line: line),
    );
    if (pots == null) return;
    final switched = line.swatchesToSwitch;
    await _repo.receive(line.mark!, pots: pots, switchSwatches: switched);
    if (!mounted) return;
    _snack(
      '${plural(pots, 'pot')} de ${line.title} en stock'
      '${switched.isEmpty ? '' : ', à la place de ${line.insteadOf!.label} dans les palettes'}.',
    );
  }

  Future<void> _share(
    List<PurchaseLine> lines,
    List<CatalogEntry> catalog,
    MatchIndex matches,
  ) async {
    final format = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Exporter la liste'),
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
    final groups = byBrand(lines);
    // On the phone: the other brands, a match or a close shade for each.
    List<Alternative> alternatives(PurchaseLine line) => line.paint == null
        ? const []
        : alternativesFor(
            line.paint!,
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
      if (mounted) _snack('L’export a échoué : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(purchaseListProvider);
    final catalog = ref.watch(catalogProvider).value ?? const [];
    final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
    final kits = (ref.watch(kitsProvider).value ?? const <Kit>[])
        .where(isActiveKit)
        .toList();
    final kitId = kits.any((k) => k.id == _kitId) ? _kitId : null;
    bool shown(PurchaseLine l) => kitId == null || l.usedBy(kitId);

    final all = list ?? PurchaseList.empty;
    final toBuy = all.toBuy.where(shown).toList();
    final ordered = all.ordered.where(shown).toList();
    final unlinked = [
      for (final u in all.unlinked)
        if (kitId == null || u.kit.id == kitId) u,
    ];
    final notFound = toBuy
        .where((l) => l.key == _notFoundKey && l.paint != null)
        .firstOrNull;

    return SectionPage(
      leading: widget.withBack
          ? IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Retour',
            )
          : null,
      title: 'Liste d’achats',
      subtitle: list == null
          ? null
          : '${all.toBuy.length} à acheter · '
                '${plural(all.ordered.length, 'commandé')}',
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UnderlineButton(
            label: 'Exporter',
            icon: Icons.ios_share,
            onPressed: all.toBuy.isEmpty
                ? null
                : () => _share(all.toBuy, catalog, matches),
          ),
          const SizedBox(width: NuancierMetrics.gapL),
          SwatchButton(
            label: 'Ajouter un article libre',
            icon: Icons.add,
            onPressed: _addFree,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kits.length > 1) ...[
            FilterGroup(
              title: 'Maquette',
              child: FilterTabs<int?>(
                options: [
                  const FilterOption(null, 'Toutes'),
                  for (final k in kits)
                    FilterOption(
                      k.id,
                      '${k.name} (${[...all.toBuy, ...all.ordered].where((l) => l.usedBy(k.id)).length})',
                    ),
                ],
                selected: kitId,
                onSelected: (id) => setState(() => _kitId = id),
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapL),
          ],
          Expanded(
            child: list == null
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _list(toBuy, ordered, unlinked, kits.isEmpty),
                      ),
                      if (notFound != null) ...[
                        const SizedBox(width: NuancierMetrics.gapL * 1.5),
                        SizedBox(
                          width: 440,
                          child: _NotFoundPanel(
                            key: ValueKey(notFound.key),
                            line: notFound,
                            catalog: catalog,
                            matches: matches,
                            onClose: () => setState(() => _notFoundKey = null),
                            onChoose: (e) => _chooseInstead(notFound, e),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _list(
    List<PurchaseLine> toBuy,
    List<PurchaseLine> ordered,
    List<UnlinkedColour> unlinked,
    bool noKit,
  ) {
    final muted = context.nuancier.mutedText;
    if (toBuy.isEmpty && ordered.isEmpty && unlinked.isEmpty) {
      return Center(
        child: Text(
          noKit
              ? 'Rien à acheter. La liste se remplit des peintures et '
                    'consommables qui manquent aux maquettes en préparation '
                    'ou en cours.'
              : 'Rien à acheter : les maquettes en préparation ou en cours '
                    'ont tout en stock.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted),
        ),
      );
    }
    return ListView(
      children: [
        _Section('À acheter (${toBuy.length})', first: true),
        if (toBuy.isEmpty)
          _hint('Rien à acheter pour l’instant.')
        else
          for (final line in toBuy) _toBuyCard(line),
        if (ordered.isNotEmpty) ...[
          _Section('Commandé (${ordered.length})'),
          for (final line in ordered) _orderedCard(line),
        ],
        if (unlinked.isNotEmpty) ...[
          const _Section('Codes sans peinture du catalogue'),
          for (final group in _byKit(unlinked)) _unlinkedRow(group),
        ],
        _hint(
          'La liste se calcule : besoins des maquettes en préparation ou en '
          'cours, moins le stock. Un article la quitte dès qu’il entre en '
          'stock.',
        ),
      ],
    );
  }

  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: NuancierMetrics.gapL),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.nuancier.mutedText),
    ),
  );

  /// "Audi R8 : couleurs 3, 7, 4 pièces".
  static String _use(PurchaseUse use) {
    final numbers = [for (final c in use.colours) c.swatch.number];
    final notes = [
      for (final e in use.extras)
        e.note == null ? 'ajouté' : 'ajouté : ${e.note}',
    ];
    final details = [
      if (numbers.isNotEmpty)
        '${numbers.length > 1 ? 'couleurs' : 'couleur'} ${numbers.join(', ')}',
      if (use.parts > 0) plural(use.parts, 'pièce'),
      ...notes,
    ];
    return details.isEmpty
        ? use.kit.name
        : '${use.kit.name} : ${details.join(', ')}';
  }

  /// The line under the code: name, then who needs it and why.
  String _details(PurchaseLine line) {
    final mark = line.mark;
    return [
      if (line.paint != null) line.paint!.paint.name,
      if (line.insteadOf != null) 'à la place de ${line.insteadOf!.label}',
      for (final use in line.uses) _use(use),
      if (line.isFree) 'ajouté à la main',
      ?mark?.note,
    ].join(' · ');
  }

  PaintCard _card(
    PurchaseLine line, {
    required StatusTone tone,
    required String status,
    required List<Widget> actions,
  }) {
    final paint = line.paint;
    return PaintCard(
      key: ValueKey(line.key),
      paintColor: paint == null
          ? AppColors.background
          : Color(paint.paint.color),
      swatchIcon: paint == null ? Icons.inventory_2_outlined : null,
      brand: paint?.brand.name ?? 'Consommable',
      code: paint?.paint.code ?? line.title,
      name: _details(line),
      statusTone: tone,
      statusLabel: status,
      selected: line.key == _notFoundKey,
      dense: true,
      trailing: Padding(
        padding: const EdgeInsets.only(right: NuancierMetrics.gapL),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, action) in actions.indexed) ...[
              if (i > 0) const SizedBox(width: NuancierMetrics.gapL),
              action,
            ],
          ],
        ),
      ),
    );
  }

  Widget _toBuyCard(PurchaseLine line) => Padding(
    padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
    child: _card(
      line,
      tone: StatusTone.toBuy,
      status: line.stock == null ? 'à acheter' : 'vide · à acheter',
      actions: [
        if (line.paint != null)
          UnderlineButton(
            label: 'Je ne trouve pas',
            onPressed: () => setState(
              () => _notFoundKey = _notFoundKey == line.key ? null : line.key,
            ),
          ),
        UnderlineButton(label: 'Commandé', onPressed: () => _order(line)),
        if (line.isFree && line.uses.isEmpty)
          UnderlineButton(
            label: 'Retirer',
            destructive: true,
            onPressed: () => _removeFree(line),
          ),
      ],
    ),
  );

  Widget _orderedCard(PurchaseLine line) {
    final at = line.mark!.orderedAt!;
    return Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
      child: _card(
        line,
        tone: StatusTone.ordered,
        status: 'commandé le ${frenchDate(at).substring(0, 5)}',
        actions: [
          UnderlineButton(
            label: 'Annuler la commande',
            onPressed: () => _cancelOrder(line),
          ),
          UnderlineButton(
            label: 'Reçu',
            icon: Icons.check,
            onPressed: () => _receive(line),
          ),
        ],
      ),
    );
  }

  /// The unlinked colours of each kit, in list order.
  static List<(Kit, List<UnlinkedColour>)> _byKit(List<UnlinkedColour> all) {
    final groups = <int, (Kit, List<UnlinkedColour>)>{};
    for (final u in all) {
      groups.putIfAbsent(u.kit.id, () => (u.kit, [])).$2.add(u);
    }
    return groups.values.toList();
  }

  /// A kit's colours whose code has no paint: not on the list until they
  /// are linked in its palette.
  Widget _unlinkedRow((Kit, List<UnlinkedColour>) group) {
    final (kit, colours) = group;
    final muted = context.nuancier.mutedText;
    final codes = [for (final u in colours) u.review.swatch.manualCode];
    final shown = codes.take(6).join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
      child: Row(
        children: [
          const SizedBox(width: NuancierMetrics.gapL),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: kit.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text:
                        ' · ${plural(codes.length, 'code')} : $shown'
                        '${codes.length > 6 ? '…' : ''}',
                    style: TextStyle(color: muted),
                  ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: NuancierMetrics.gapM),
          UnderlineButton(
            label: 'Palette',
            onPressed: () =>
                openKitTab(context, kit.id, PrepStep.palette, kit: kit),
          ),
        ],
      ),
    );
  }
}

/// A small grey title over a section of the list.
class _Section extends StatelessWidget {
  const _Section(this.title, {this.first = false});

  final String title;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: first ? 0 : NuancierMetrics.gapL * 1.5,
        bottom: NuancierMetrics.gapS,
      ),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: context.nuancier.mutedText,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// "Reçu": how many pots arrived (closed), 1 by default.
class _ReceiveDialog extends StatefulWidget {
  const _ReceiveDialog({required this.line});

  final PurchaseLine line;

  @override
  State<_ReceiveDialog> createState() => _ReceiveDialogState();
}

class _ReceiveDialogState extends State<_ReceiveDialog> {
  var _pots = 1;

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final text = Theme.of(context).textTheme;
    final muted = context.nuancier.mutedText;
    final switched = line.swatchesToSwitch.length;
    return AlertDialog(
      title: Text('Reçu · ${line.title}'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Pots reçus (fermés)', style: text.bodyLarge),
                ),
                NuancierCounter(
                  value: _pots,
                  onDecrement: _pots > 1 ? () => setState(() => _pots--) : null,
                  onIncrement: _pots < 99
                      ? () => setState(() => _pots++)
                      : null,
                  decrementLabel: 'Un pot de moins',
                  incrementLabel: 'Un pot de plus',
                ),
              ],
            ),
            if (switched > 0) ...[
              const SizedBox(height: NuancierMetrics.gapL),
              Text(
                switched == 1
                    ? 'Il devient la peinture choisie de la couleur qui '
                          'demandait ${line.insteadOf!.label}.'
                    : 'Il devient la peinture choisie des $switched '
                          'couleurs qui demandaient ${line.insteadOf!.label}.',
                style: text.bodyMedium?.copyWith(color: muted),
              ),
            ],
          ],
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(
          label: 'Ajouter au stock',
          onPressed: () => Navigator.pop(context, _pots),
        ),
      ],
    );
  }
}

/// "Je ne trouve pas": the brands the shop sells, then the paints to buy
/// instead in those brands; "Choisir" orders one in place of the line.
class _NotFoundPanel extends StatefulWidget {
  const _NotFoundPanel({
    super.key,
    required this.line,
    required this.catalog,
    required this.matches,
    required this.onClose,
    required this.onChoose,
  });

  final PurchaseLine line;
  final List<CatalogEntry> catalog;
  final MatchIndex matches;
  final VoidCallback onClose;
  final ValueChanged<CatalogEntry> onChoose;

  @override
  State<_NotFoundPanel> createState() => _NotFoundPanelState();
}

class _NotFoundPanelState extends State<_NotFoundPanel> {
  /// Brands left unticked (the shop does not sell them), kept while the
  /// app runs.
  static final _unticked = <int>{};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = context.nuancier.mutedText;
    final wanted = widget.line.paint!;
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

    return Card(
      child: ListView(
        padding: const EdgeInsets.all(NuancierMetrics.gapL * 1.5),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Je ne trouve pas', style: text.headlineSmall),
              ),
              IconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close),
                tooltip: 'Fermer',
              ),
            ],
          ),
          Text(
            '${wanted.label} ${wanted.paint.name}',
            style: text.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: NuancierMetrics.gapL),
          Text(
            'Marques vendues par le site',
            style: text.labelMedium?.copyWith(color: muted),
          ),
          for (final b in brands)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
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
          const SizedBox(height: NuancierMetrics.gapM),
          Text(
            'À commander à la place',
            style: text.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: NuancierMetrics.gapS),
          if (alternatives.isEmpty)
            Text(
              'Rien dans ces marques : ni correspondance enregistrée, ni '
              'teinte voisine.',
              style: text.bodySmall?.copyWith(color: muted),
            ),
          for (final a in alternatives)
            Padding(
              padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
              child: PaintCard(
                paintColor: Color(a.entry.paint.color),
                brand: a.entry.brand.name,
                code: a.entry.paint.code,
                name: '${alternativeLabel(a)} · ${a.entry.paint.name}',
                statusTone: hasPot(a.entry.stock)
                    ? stockTone(a.entry.stock)
                    : StatusTone.toBuy,
                statusLabel: hasPot(a.entry.stock)
                    ? stockText(a.entry.stock)
                    : 'pas en stock',
                trailing: Padding(
                  padding: const EdgeInsets.only(right: NuancierMetrics.gapM),
                  child: UnderlineButton(
                    label: 'Choisir',
                    onPressed: () => widget.onChoose(a.entry),
                  ),
                ),
              ),
            ),
          const SizedBox(height: NuancierMetrics.gapS),
          Text(
            'Choisir la commande à la place : à « Reçu », elle devient la '
            'peinture des couleurs concernées. Les teintes voisines sont '
            'indicatives.',
            style: text.bodySmall?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
