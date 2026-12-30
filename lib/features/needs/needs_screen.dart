import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show KitExtraNeed;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/status_tag.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../kits/kit_repository.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../stock/consumable_kinds.dart';
import '../stock/stock_repository.dart';
import 'add_need_dialog.dart';
import 'kit_needs.dart';
import 'needs_repository.dart';
import '../variants/variant_data.dart' show SwatchLabel;

enum _Filter { all, toBuy, owned }

/// The « Besoins » tab of a kit (brick 8.2): every paint its active scheme
/// calls for, as the palette chose or proposed it, and what Eric added by
/// hand (primer, varnish…), each with its stock state. The shopping list
/// (8.3) is made of these needs.
class NeedsScreen extends ConsumerStatefulWidget {
  const NeedsScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<NeedsScreen> createState() => _NeedsScreenState();
}

class _NeedsScreenState extends ConsumerState<NeedsScreen> {
  var _filter = _Filter.all;

  NeedsRepository get _repo => ref.read(needsRepositoryProvider);

  void _snack(String text, {VoidCallback? onUndo}) =>
      ScaffoldMessenger.of(context).showNotice(text, onUndo: onUndo);

  Future<void> _add() async {
    final need = await showAddNeedDialog(context);
    if (need == null) return;
    if (need.paintId case final paintId?) {
      await _repo.addPaint(widget.kitId, paintId, note: need.note);
    } else if (need.label case final label?) {
      await _repo.addConsumable(widget.kitId, label, note: need.note);
    }
  }

  Future<void> _editNote(NeedLine line) async {
    final extra = line.extras.first;
    final note = await showTextInputDialog(
      context,
      title: 'Note · ${line.title}',
      label: 'Pourquoi ce besoin (vernis final, 2 couches…)',
      confirmLabel: 'Enregistrer',
      initialValue: extra.note ?? '',
    );
    if (note == null) return;
    await _repo.setNote(extra.id, note);
  }

  Future<void> _remove(NeedLine line) async {
    final removed = List<KitExtraNeed>.of(line.extras);
    for (final extra in removed) {
      await _repo.remove(extra.id);
    }
    _snack(
      line.colours.isEmpty
          ? '${line.title} retiré des besoins.'
          : 'Ajout retiré : ${line.title} reste demandé par la notice.',
      onUndo: () async {
        for (final extra in removed) {
          await _repo.restore(extra);
        }
      },
    );
  }

  bool _shown(NeedLine line) => switch (_filter) {
    _Filter.all => true,
    _Filter.toBuy => line.toBuy,
    _Filter.owned => !line.toBuy,
  };

  @override
  Widget build(BuildContext context) {
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    if (kit == null) return const Scaffold();
    final needs = ref.watch(kitNeedsProvider(widget.kitId));
    final scheme = ref.watch(resolvedSchemeProvider(widget.kitId))?.scheme;

    return Scaffold(
      // The keyboard of the dialogs covers the screen instead of squeezing
      // it.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: PrepStep.needs),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: needs == null
                          ? const Center(child: CircularProgressIndicator())
                          : _list(needs, scheme),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(width: 320, child: _panel(needs)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(KitNeeds needs, String? scheme) {
    final text = Theme.of(context).textTheme;
    final muted = context.nuancier.mutedText;
    final all = needs.all;
    final subtitle = [
      if (scheme != null) 'Schéma $scheme',
      plural(all.length, 'article'),
      if (needs.toBuy > 0) '${needs.toBuy} à acheter',
    ].join(' · ');
    final fromManual = needs.fromManual.where(_shown).toList();
    final added = needs.added.where(_shown).toList();
    final supplies = needs.supplies.where(_shown).toList();
    final empty = all.isEmpty && needs.mixes.isEmpty && needs.unlinked.isEmpty;

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(
        top: NuancierMetrics.gapL * 1.5,
        bottom: NuancierMetrics.gapS,
      ),
      child: Text(
        title.toUpperCase(),
        style: text.labelMedium?.copyWith(
          color: muted,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Besoins', style: text.headlineSmall),
        const SizedBox(height: NuancierMetrics.gapXs),
        Text(subtitle, style: text.bodyMedium?.copyWith(color: muted)),
        const SizedBox(height: NuancierMetrics.gapL),
        FilterGroup(
          title: 'État',
          child: FilterTabs<_Filter>(
            options: [
              FilterOption(_Filter.all, 'Tous (${all.length})'),
              FilterOption(_Filter.toBuy, 'À acheter (${needs.toBuy})'),
              FilterOption(
                _Filter.owned,
                'En stock (${all.length - needs.toBuy})',
              ),
            ],
            selected: _filter,
            onSelected: (f) => setState(() => _filter = f),
          ),
        ),
        Expanded(
          child: empty
              ? Center(
                  child: Text(
                    'Aucun besoin pour l’instant. Validez le tableau des '
                    'couleurs (onglet 2) ou ajoutez un besoin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                )
              : ListView(
                  children: [
                    if (fromManual.isNotEmpty) ...[
                      section('Tirés de la notice'),
                      for (final line in fromManual) _card(line),
                    ],
                    if (_filter == _Filter.all && needs.mixes.isNotEmpty) ...[
                      section('Mélanges et couches, pour information'),
                      for (final r in needs.mixes) _infoRow(r),
                    ],
                    if (_filter == _Filter.all &&
                        needs.unlinked.isNotEmpty) ...[
                      section('À relier au nuancier'),
                      for (final r in needs.unlinked)
                        _infoRow(r, toPalette: true),
                    ],
                    if (supplies.isNotEmpty) ...[
                      section('Besoins des décalques'),
                      for (final line in supplies) _card(line),
                    ],
                    if (added.isNotEmpty) ...[
                      section('Ajoutés à la main'),
                      for (final line in added) _card(line),
                    ],
                    if (fromManual.isEmpty &&
                        added.isEmpty &&
                        supplies.isEmpty &&
                        !empty)
                      Padding(
                        padding: const EdgeInsets.only(
                          top: NuancierMetrics.gapL * 2,
                        ),
                        child: Text(
                          _filter == _Filter.toBuy
                              ? 'Rien à acheter : tout est en stock.'
                              : 'Rien en stock pour cette maquette.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  /// "couleurs 1, 4 · 12 pièces · à la place de XF-1 · ajouté : vernis".
  String _details(NeedLine line) {
    if (line.kind case final kind?) {
      // The product of the stock that meets it, or what would do.
      return hasPot(line.stock)
          ? line.stock!.label ?? ''
          : 'n’importe quel produit de ce type : ${kind.examples}';
    }
    final numbers = [for (final c in line.colours) c.swatch.label];
    final notes = [
      for (final e in line.extras)
        e.note == null ? 'ajouté' : 'ajouté : ${e.note}',
    ];
    return [
      ?line.paint?.shownName,
      if (numbers.isNotEmpty)
        '${numbers.length > 1 ? 'couleurs' : 'couleur'} ${numbers.join(', ')}',
      if (line.parts > 0) plural(line.parts, 'pièce'),
      if (line.insteadOf.isNotEmpty)
        'à la place de ${line.insteadOf.join(', ')}',
      ...notes,
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  Widget _card(NeedLine line) {
    final paint = line.paint;
    final (tone, status) = !line.toBuy
        ? (stockTone(line.stock), stockText(line.stock))
        : (
            StatusTone.toBuy,
            line.stock == null ? 'à acheter' : 'vide · à acheter',
          );
    return PaintCard(
      key: ValueKey(
        paint != null
            ? 'p:${paint.paint.id}'
            : line.kind != null
            ? 'g:${line.kind!.name}'
            : 'c:${line.title}',
      ),
      paintColor: paint == null
          ? AppColors.background
          : Color(paint.paint.color),
      swatchIcon: paint == null ? Icons.inventory_2_outlined : null,
      brand: paint?.brand.name ?? 'Consommable',
      code: paint?.paint.code ?? line.kind?.label ?? line.title,
      name: _details(line),
      statusTone: tone,
      statusLabel: status,
      onTap: line.extras.isEmpty ? null : () => _editNote(line),
      dense: true,
      trailing: line.extras.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(right: NuancierMetrics.gapL),
              child: UnderlineButton(
                label: line.colours.isEmpty ? 'Retirer' : 'Retirer l’ajout',
                destructive: true,
                onPressed: () => _remove(line),
              ),
            ),
    );
  }

  /// A colour with no paint to count: a mix, or a code to link.
  Widget _infoRow(SwatchReview review, {bool toPalette = false}) {
    final swatch = review.swatch;
    final muted = context.nuancier.mutedText;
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
                    text: swatch.manualCode,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  TextSpan(
                    text: ' · couleur ${swatch.label}',
                    style: TextStyle(color: muted),
                  ),
                ],
              ),
            ),
          ),
          if (toPalette)
            UnderlineButton(
              label: 'Palette',
              onPressed: () =>
                  openKitTab(context, widget.kitId, PrepStep.palette),
            ),
        ],
      ),
    );
  }

  Widget _panel(KitNeeds? needs) {
    final text = Theme.of(context).textTheme;
    final muted = context.nuancier.mutedText;
    Widget count(String label, int value) => Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyLarge)),
          Text(
            '$value',
            style: text.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    final all = needs?.all ?? const <NeedLine>[];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Résumé', style: text.headlineSmall),
            const SizedBox(height: NuancierMetrics.gapL),
            count('Peintures', all.where((l) => !l.isConsumable).length),
            count('Consommables', all.where((l) => l.isConsumable).length),
            count('À acheter', needs?.toBuy ?? 0),
            count(
              'Ajoutés à la main',
              all.where((l) => l.extras.isNotEmpty).length,
            ),
            const SizedBox(height: NuancierMetrics.gapL),
            SwatchButton(
              label: 'Ajouter un besoin',
              icon: Icons.add,
              onPressed: _add,
            ),
            const SizedBox(height: NuancierMetrics.gapL),
            Text(
              'Les besoins tirés de la notice suivent la palette (schéma '
              'actif) et le stock. Ajoutez ici ce que la notice ne donne '
              'pas : apprêt, vernis, mastic, une teinte en plus.',
              style: text.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
