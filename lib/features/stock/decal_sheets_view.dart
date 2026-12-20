/// Category « Décalques » of the stock (brick 10d-2, maquette
/// `docs/screens/Planches_decal.dc.html`): the aftermarket sheets, filtered
/// « Toutes | En stock | Affectées », and the card of the one chosen
/// (state, kit, marking notice). The actions are shared with the kit's
/// card (« Décalques » of `kit_form_screen.dart`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show DecalSheetState, Kit, KitStatus;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/utils/text_search.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/labeled_switch.dart';
import '../../core/widgets/list_table.dart' show TableHint;
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/status_tag.dart';
import '../kits/kit_repository.dart';
import '../manual/page_import_flow.dart';
import '../steps/marking_steps.dart';
import 'decal_sheets.dart';
import 'sheet_dialog.dart';

enum _Shown { all, inStock, assigned }

/// Status of a sheet on its card: to buy, ordered, or its state.
(StatusTone, String) sheetStatus(SheetEntry entry) {
  if (entry.ordered) return (StatusTone.ordered, 'commandée');
  if (entry.toBuy) return (StatusTone.toBuy, 'à acheter');
  return switch (entry.sheet.stockState) {
    DecalSheetState.started => (StatusTone.opened, 'entamée'),
    DecalSheetState.usedUp => (StatusTone.missing, 'épuisée'),
    _ => (StatusTone.inStock, 'neuve'),
  };
}

/// « + Ajouter une planche »: a new sheet, in stock or on [kitId]. Returns
/// its id.
Future<int?> addSheet(BuildContext context, WidgetRef ref, {int? kitId}) async {
  final input = await showSheetDialog(context);
  if (input == null) return null;
  return ref
      .read(decalSheetRepositoryProvider)
      .addSheet(
        input.fields,
        state: input.state,
        kitId: kitId,
        toBuy: input.toBuy,
      );
}

/// Puts [entry] on [kitId] (null: back in stock), after confirming what it
/// takes away from its kit. False when Eric gave up.
Future<bool> assignSheet(
  BuildContext context,
  WidgetRef ref,
  SheetEntry entry,
  int? kitId,
) async {
  final repo = ref.read(decalSheetRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  final kit = entry.kit;
  if (kit != null && kit.id != kitId) {
    final leaving = await repo.leaving(entry.sheet.id);
    if (leaving.placed + leaving.pages > 0) {
      if (!context.mounted) return false;
      final lost = [
        if (leaving.placed > 0)
          '${plural(leaving.placed, 'décalque')} posé${leaving.placed > 1 ? 's' : ''}',
        if (leaving.pages > 0)
          '${plural(leaving.pages, 'page')} de sa notice de marquage',
      ].join(' et ');
      final yes = await showConfirmDialog(
        context,
        title: kitId == null
            ? 'Remettre ${entry.title} en stock ?'
            : 'Changer ${entry.title} de maquette ?',
        message:
            'Une planche va sur une seule maquette. $lost sur la notice '
            'de ${kit.name} ${leaving.placed + leaving.pages > 1 ? 'seront supprimés' : 'sera supprimé'}.',
        confirmLabel: kitId == null ? 'Remettre en stock' : 'Changer',
      );
      if (!yes) return false;
    }
  }
  final files = await repo.assign(entry.sheet.id, kitId);
  await _deleteFiles(ref, files);
  final target = kitId == null
      ? null
      : ref.read(kitsProvider).value?.where((k) => k.id == kitId).firstOrNull;
  messenger.showNotice(
    target == null
        ? '${entry.title} remise en stock.'
        : '${entry.title} sur ${target.name}.',
  );
  return true;
}

Future<void> _deleteFiles(WidgetRef ref, List<String> files) async {
  if (files.isEmpty) return;
  final store = await ref.read(photoStoreProvider.future);
  for (final path in files) {
    await store.delete(path);
  }
}

/// « Affecter à une maquette »: the kits not finished, the sheet's own
/// first. Returns the kit chosen.
Future<Kit?> chooseKit(BuildContext context, {int? currentKitId}) =>
    showDialog<Kit>(
      context: context,
      builder: (_) => _KitChoiceDialog(currentKitId: currentKitId),
    );

class _KitChoiceDialog extends ConsumerWidget {
  const _KitChoiceDialog({required this.currentKitId});

  final int? currentKitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kits = [
      for (final k in ref.watch(kitsProvider).value ?? const <Kit>[])
        if (k.status != KitStatus.finished) k,
    ]..sort((a, b) => naturalCompare(searchKey(a.name), searchKey(b.name)));
    return AlertDialog(
      title: const Text('Affecter à une maquette'),
      content: SizedBox(
        width: 480,
        height: 420,
        child: kits.isEmpty
            ? const Center(
                child: Text('Aucune maquette en cours ni en réserve.'),
              )
            : ListView.separated(
                itemCount: kits.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: NuancierMetrics.gapS),
                itemBuilder: (context, i) {
                  final kit = kits[i];
                  return NuancierTile(
                    key: ValueKey('kit-choice-${kit.id}'),
                    selected: kit.id == currentKitId,
                    onTap: () => Navigator.pop(context, kit),
                    child: Padding(
                      padding: const EdgeInsets.all(NuancierMetrics.gapM),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: kit.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(
                              text:
                                  ' · ${[kit.manufacturer, kit.reference, kit.scale].where((s) => s.isNotEmpty).join(' ')}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

/// « Importer la notice de marquage »: pages added at the end of the kit's
/// manual, marked as its marking pages (all schemes; the scheme changes at
/// the step cutting).
Future<void> importSheetNotice(
  BuildContext context,
  WidgetRef ref,
  SheetEntry entry,
) async {
  final kit = entry.kit;
  if (kit == null) return;
  final source = await choosePageSource(context);
  if (source == null || !context.mounted) return;
  final pages = await runPageImport(
    context,
    ref,
    kitId: kit.id,
    source: source,
  );
  if (pages.isEmpty) return;
  await ref
      .read(decalSheetRepositoryProvider)
      .setNoticePages(entry.sheet.id, pages);
  final marking = ref.read(markingRepositoryProvider);
  for (final pageId in pages) {
    await marking.setPageMarking(kit.id, pageId);
  }
}

/// Deletes [entry] after confirmation, with what it had on its kit.
Future<void> deleteSheet(
  BuildContext context,
  WidgetRef ref,
  SheetEntry entry,
) async {
  final leaving = await ref
      .read(decalSheetRepositoryProvider)
      .leaving(entry.sheet.id);
  if (!context.mounted) return;
  final yes = await showConfirmDialog(
    context,
    title: 'Supprimer ${entry.title} ?',
    message: [
      'La planche quitte le stock.',
      if (entry.kit case final kit? when leaving.placed + leaving.pages > 0)
        'Ses décalques posés et sa notice de marquage sur ${kit.name} '
            'seront supprimés.',
    ].join(' '),
    confirmLabel: 'Supprimer',
  );
  if (!yes) return;
  final files = await ref
      .read(decalSheetRepositoryProvider)
      .deleteSheet(entry.sheet.id);
  await _deleteFiles(ref, files);
}

/// The sheets of the stock and the card of the one chosen.
class DecalSheetsView extends ConsumerStatefulWidget {
  const DecalSheetsView({super.key, required this.query});

  /// Text of the stock's search field.
  final String query;

  @override
  ConsumerState<DecalSheetsView> createState() => _DecalSheetsViewState();
}

class _DecalSheetsViewState extends ConsumerState<DecalSheetsView> {
  var _shown = _Shown.all;
  int? _selectedId;

  @override
  Widget build(BuildContext context) {
    final sheets = ref.watch(aftermarketSheetsProvider);
    final all = sheets.value ?? const <SheetEntry>[];
    final inStock = all.where((s) => !s.assigned).length;
    final visible = [
      for (final s in all)
        if (switch (_shown) {
              _Shown.all => true,
              _Shown.inStock => !s.assigned,
              _Shown.assigned => s.assigned,
            } &&
            matchesSearch(widget.query, [
              s.title,
              s.sheet.subject,
              s.sheet.scale,
              s.kit?.name ?? '',
            ]))
          s,
    ];
    final selected =
        all.where((s) => s.sheet.id == _selectedId).firstOrNull ??
        visible.firstOrNull;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilterGroup(
                title: 'Afficher',
                child: FilterTabs<_Shown>(
                  options: [
                    FilterOption(_Shown.all, 'Toutes · ${all.length}'),
                    FilterOption(_Shown.inStock, 'En stock · $inStock'),
                    FilterOption(
                      _Shown.assigned,
                      'Affectées · ${all.length - inStock}',
                    ),
                  ],
                  selected: _shown,
                  onSelected: (s) => setState(() => _shown = s),
                ),
              ),
              const SizedBox(height: NuancierMetrics.gapM),
              Expanded(
                child: !sheets.hasValue
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        itemCount: visible.length + 1,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: NuancierMetrics.gapS),
                        itemBuilder: (context, i) {
                          if (i == visible.length) {
                            return TableHint(
                              all.isEmpty
                                  ? 'Aucune planche du commerce. Les planches '
                                        'des boîtes restent sur la fiche de '
                                        'chaque maquette.'
                                  : visible.isEmpty
                                  ? 'Rien ne correspond.'
                                  : 'Une planche va sur une seule maquette.',
                            );
                          }
                          final entry = visible[i];
                          final (tone, status) = sheetStatus(entry);
                          return PaintCard(
                            key: ValueKey('sheet-${entry.sheet.id}'),
                            paintColor: entry.toBuy
                                ? AppColors.border
                                : AppColors.text,
                            swatchIcon: Icons.layers_outlined,
                            brand: sheetDetails(entry.sheet),
                            code: entry.title,
                            name: entry.kit?.name ?? 'en stock',
                            statusTone: tone,
                            statusLabel: status,
                            selected: entry.sheet.id == selected?.sheet.id,
                            onTap: () =>
                                setState(() => _selectedId = entry.sheet.id),
                            dense: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(width: NuancierMetrics.gapL),
        SizedBox(
          width: 380,
          child: selected == null
              ? const SizedBox()
              : _SheetCard(key: ValueKey(selected.sheet.id), entry: selected),
        ),
      ],
    );
  }
}

/// The card of a sheet: state, kit, marking notice, actions.
class _SheetCard extends ConsumerWidget {
  const _SheetCard({super.key, required this.entry});

  final SheetEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.nuancier.mutedText);
    final repo = ref.read(decalSheetRepositoryProvider);
    final sheet = entry.sheet;
    final kit = entry.kit;

    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(
        top: NuancierMetrics.gapL,
        bottom: NuancierMetrics.gapXs,
      ),
      child: Text(
        title.toUpperCase(),
        style: text.labelMedium?.copyWith(
          color: context.nuancier.mutedText,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  Text(
                    [
                      sheet.brand,
                      sheet.scale,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    style: muted,
                  ),
                  Text(entry.title, style: text.titleLarge),
                  if (sheet.subject.isNotEmpty)
                    Text(sheet.subject, style: text.bodyMedium),
                  heading('État'),
                  FilterTabs<DecalSheetState>(
                    options: const [
                      FilterOption(DecalSheetState.fresh, 'Neuve'),
                      FilterOption(DecalSheetState.started, 'Entamée'),
                      FilterOption(DecalSheetState.usedUp, 'Épuisée'),
                    ],
                    selected: sheet.stockState ?? DecalSheetState.fresh,
                    onSelected: (state) => repo.setState(sheet.id, state),
                  ),
                  const SizedBox(height: NuancierMetrics.gapS),
                  if (entry.ordered)
                    Text(
                      'Commandée : elle entre en stock à « Reçu » (écran '
                      '« Commandé »).',
                      style: muted,
                    )
                  else
                    LabeledSwitch(
                      key: const Key('sheet-card-to-buy'),
                      label: 'À acheter',
                      value: entry.toBuy,
                      onChanged: (value) => repo.setToBuy(sheet.id, value),
                    ),
                  heading('Maquette'),
                  Text(
                    kit == null
                        ? 'En stock, sur aucune maquette.'
                        : '${kit.name} · ${plural(entry.placed, 'décalque')} '
                              'posé${entry.placed > 1 ? 's' : ''} sur la notice.',
                    style: text.bodyMedium,
                  ),
                  Text(
                    'Une planche va sur une seule maquette. L’affecter '
                    'ailleurs la retire de la première (et ses décalques '
                    'posés, après confirmation).',
                    style: muted,
                  ),
                  if (kit != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: UnderlineButton(
                        label: 'Remettre en stock',
                        onPressed: () => assignSheet(context, ref, entry, null),
                      ),
                    ),
                  heading('Notice de marquage'),
                  Text(
                    entry.noticePages.isEmpty
                        ? 'Pas encore importée.'
                        : '${plural(entry.noticePages.length, 'page')} dans '
                              'la notice de ${kit?.name ?? ''} (page'
                              '${entry.noticePages.length > 1 ? 's' : ''} '
                              '${[for (final p in entry.noticePages) p.pageNumber].join(', ')}).',
                    style: text.bodyMedium,
                  ),
                  if (kit == null)
                    Text(
                      'Affectez la planche à une maquette pour importer sa '
                      'notice.',
                      style: muted,
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: UnderlineButton(
                        label: 'Importer la notice de marquage',
                        icon: Icons.add,
                        onPressed: () => importSheetNotice(context, ref, entry),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            Row(
              children: [
                UnderlineButton(
                  label: 'Modifier',
                  onPressed: () async {
                    final input = await showSheetDialog(context, sheet: sheet);
                    if (input == null) return;
                    await repo.updateSheet(sheet.id, input.fields);
                  },
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                UnderlineButton(
                  label: 'Supprimer',
                  destructive: true,
                  onPressed: () => deleteSheet(context, ref, entry),
                ),
              ],
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            SwatchButton(
              label: kit == null
                  ? 'Affecter à une maquette'
                  : 'Changer de maquette',
              onPressed: () async {
                final target = await chooseKit(context, currentKitId: kit?.id);
                if (target == null || !context.mounted) return;
                await assignSheet(context, ref, entry, target.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
