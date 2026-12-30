/// « Décalques » of a kit's card (brick 10d-2, maquette
/// `docs/screens/FicheAchats_decal.dc.html`): its sheets (the box's, then
/// the aftermarket ones with « Retirer »), « + Ajouter une planche » (one of
/// the stock, or a new one), and the decal supplies it needs.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show DecalSheet, DecalSheetOrigin;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart' show kMinTouchTarget;
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../needs/kit_needs.dart';
import '../placements/decal_repository.dart';
import '../stock/consumable_kinds.dart';
import '../stock/decal_sheets.dart';
import '../stock/decal_sheets_view.dart';
import '../stock/pot_count.dart';
import '../variants/variant_data.dart' show VariantData;
import '../variants/variant_repository.dart';

class KitDecalsSection extends ConsumerWidget {
  const KitDecalsSection({super.key, required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.nuancier.mutedText);
    final sheets = ref.watch(decalSheetsProvider(kitId)).value ?? const [];
    final placed = ref.watch(placedDecalsProvider(kitId)).value ?? const [];
    final entries = {
      for (final e
          in ref.watch(aftermarketSheetsProvider).value ?? const <SheetEntry>[])
        e.sheet.id: e,
    };
    final supplies = ref.watch(kitNeedsProvider(kitId))?.supplies ?? const [];
    final variants = ref.watch(variantsProvider(kitId)).value ?? const [];
    int placedOn(int sheetId) =>
        placed.where((d) => d.sheet.id == sheetId && !d.linked).length;

    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
      child: Text(title, style: text.titleMedium),
    );

    return Column(
      key: const Key('kit-decals'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('Décalques'),
        for (final sheet in sheets)
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: sheetTitle(sheet),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(
                          text: sheet.origin == DecalSheetOrigin.kit
                              ? '  ${plural(placedOn(sheet.id), 'décalque')} '
                                    'posé${placedOn(sheet.id) > 1 ? 's' : ''} '
                                    'sur la notice'
                              : '  du commerce · '
                                    '${sheetStateText(sheet.stockState)} · '
                                    '${plural(placedOn(sheet.id), 'décalque')}',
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
                // Kept for one variant (brick 9), or for every scheme.
                if (sheet.origin == DecalSheetOrigin.aftermarket &&
                    variants.isNotEmpty) ...[
                  _SheetVariant(sheet: sheet, variants: variants),
                  const SizedBox(width: NuancierMetrics.gapL),
                ],
                if (sheet.origin == DecalSheetOrigin.aftermarket &&
                    entries[sheet.id] != null)
                  UnderlineButton(
                    label: 'Retirer',
                    onPressed: () =>
                        assignSheet(context, ref, entries[sheet.id]!, null),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: UnderlineButton(
            label: 'Ajouter une planche',
            icon: Icons.add,
            onPressed: () => _addSheet(context, ref),
          ),
        ),
        Text(
          'Propose les planches du Stock (catégorie Décalques), ou en crée '
          'une nouvelle.',
          style: muted,
        ),
        if (supplies.isNotEmpty) ...[
          const SizedBox(height: NuancierMetrics.gapL),
          heading('Besoins des décalques'),
          for (final line in supplies)
            SizedBox(
              height: 32,
              child: Row(
                children: [
                  Expanded(child: Text(line.kind!.label)),
                  Text(
                    hasPot(line.stock) ? line.stock!.label ?? '' : 'à acheter',
                    style: TextStyle(
                      color: hasPot(line.stock)
                          ? AppColors.textSecondary
                          : AppColors.missingText,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _addSheet(BuildContext context, WidgetRef ref) async {
    final inStock = [
      for (final e
          in ref.read(aftermarketSheetsProvider).value ?? const <SheetEntry>[])
        if (!e.assigned) e,
    ];
    // A sheet of the stock, or null for « Nouvelle planche ».
    final choice = await showDialog<({SheetEntry? sheet})>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter une planche'),
        content: SizedBox(
          width: 480,
          child: inStock.isEmpty
              ? const Text('Aucune planche en stock : créez-la.')
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 400),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: inStock.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: NuancierMetrics.gapS),
                    itemBuilder: (context, i) {
                      final e = inStock[i];
                      final (_, status) = sheetStatus(e);
                      return NuancierTile(
                        key: ValueKey('stock-sheet-${e.sheet.id}'),
                        onTap: () => Navigator.pop(context, (sheet: e)),
                        child: Padding(
                          padding: const EdgeInsets.all(NuancierMetrics.gapM),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: e.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      ' · ${[sheetDetails(e.sheet), status].where((s) => s.isNotEmpty).join(' · ')}',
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
        ),
        actions: [
          UnderlineButton(
            label: 'Annuler',
            onPressed: () => Navigator.pop(context),
          ),
          UnderlineButton(
            label: 'Nouvelle planche',
            icon: Icons.add,
            onPressed: () => Navigator.pop(context, (sheet: null)),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice.sheet case final sheet?) {
      await assignSheet(context, ref, sheet, kitId);
    } else {
      await addSheet(context, ref, kitId: kitId);
    }
  }
}

/// Which scheme an aftermarket sheet serves: every one, or one variant.
class _SheetVariant extends ConsumerWidget {
  const _SheetVariant({required this.sheet, required this.variants});

  final DecalSheet sheet;
  final List<VariantData> variants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kept = variants.where((v) => v.id == sheet.variantId).firstOrNull;
    return PopupMenuButton<int>(
      tooltip: 'Schéma qui utilise la planche',
      // A menu value is never null: 0 for every scheme.
      onSelected: (id) => ref
          .read(variantRepositoryProvider)
          .keepSheetFor(sheet.id, id == 0 ? null : id),
      itemBuilder: (_) => [
        const PopupMenuItem(value: 0, child: Text('Tous les schémas')),
        for (final v in variants)
          PopupMenuItem(
            value: v.id,
            child: Text('Variante « ${v.variant.name} »'),
          ),
      ],
      child: SizedBox(
        height: kMinTouchTarget,
        child: Row(
          children: [
            Text(kept == null ? 'tous schémas' : '« ${kept.variant.name} »'),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
