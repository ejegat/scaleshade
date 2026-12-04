import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/section_page.dart';
import '../catalog/catalog_repository.dart';
import 'shopping_repository.dart';

/// Shopping list: the paints added from a kit's palette or after a
/// "Racheter ?" prompt. Sharing as PDF / Markdown comes with brick 8.
class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});

  static String originText(ShoppingOrigin origin) => switch (origin) {
    ShoppingOrigin.review => 'bilan d’une maquette',
    ShoppingOrigin.restock => 'à racheter',
    ShoppingOrigin.manual => 'ajout manuel',
  };

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    ShoppingItem item,
    String label,
  ) async {
    final repo = ref.read(shoppingRepositoryProvider);
    await repo.remove(item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label retirée de la liste'),
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () => repo.restore(item),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(shoppingItemsProvider);
    final catalog = ref.watch(catalogProvider).value ?? const [];
    final byId = {for (final e in catalog) e.paint.id: e};
    final lines = [
      for (final item in items.value ?? const <ShoppingItem>[])
        if (byId[item.paintId] case final entry?) (item: item, entry: entry),
    ];
    final pots = lines.fold(0, (sum, l) => sum + l.item.potCount);

    return SectionPage(
      title: "Liste d'achats",
      subtitle: items.hasValue && lines.isNotEmpty
          ? '${plural(lines.length, 'référence')} · ${plural(pots, 'pot')}'
          : null,
      child: switch (items) {
        AsyncValue(hasValue: false) => const Center(
          child: CircularProgressIndicator(),
        ),
        _ when lines.isEmpty => const ComingSoon(
          icon: Icons.shopping_cart_outlined,
          message:
              'Rien à acheter pour l’instant.\n'
              'Ajoutez les couleurs manquantes depuis la palette d’une '
              'maquette (« Ajouter à la liste d’achats »).',
        ),
        _ => ListTable(
          columns: const [
            TableColumn('Teinte', width: 56),
            TableColumn('Marque', width: 120),
            TableColumn('Code', width: 120),
            TableColumn('Nom'),
            TableColumn('Pots', width: 80),
            TableColumn('Origine', width: 200),
            TableColumn('', width: 56),
          ],
          rowCount: lines.length,
          footer: const TableHint(
            'Le partage de la liste vers le téléphone (PDF ou Markdown) '
            'arrivera avec la brique 8.',
          ),
          cellsOf: (i) {
            final (:item, :entry) = lines[i];
            return [
              Align(
                alignment: Alignment.centerLeft,
                child: ColorTile(color: Color(entry.paint.color)),
              ),
              Text(entry.brand.name, overflow: TextOverflow.ellipsis),
              Text(
                entry.paint.code,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.paint.name, overflow: TextOverflow.ellipsis),
                  Text(
                    entry.paint.range,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text('${item.potCount}'),
              Text(
                originText(item.origin),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              IconButton(
                onPressed: () => _remove(context, ref, item, entry.label),
                icon: const Icon(Icons.close),
                tooltip: 'Retirer de la liste',
              ),
            ];
          },
        ),
      },
    );
  }
}
