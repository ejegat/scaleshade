import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/manage_list.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/text_input_dialog.dart';
import 'kit_repository.dart';

/// "Gérer les marques": kit manufacturers offered in the kit form.
class KitBrandsScreen extends ConsumerWidget {
  const KitBrandsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brands = ref.watch(kitBrandsProvider).value ?? const <KitBrand>[];
    final kits = ref.watch(kitsProvider).value ?? const <Kit>[];
    final repo = ref.read(kitRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    int kitCount(KitBrand b) =>
        kits.where((k) => k.manufacturer == b.name).length;

    Future<void> add() async {
      final name = await showTextInputDialog(
        context,
        title: 'Ajouter une marque',
        label: 'Nom de la marque',
        confirmLabel: 'Ajouter',
      );
      if (name != null) await repo.addKitBrand(name);
    }

    Future<void> rename(KitBrand brand) async {
      final name = await showTextInputDialog(
        context,
        title: 'Renommer la marque',
        label: 'Nom de la marque',
        confirmLabel: 'Renommer',
        initialValue: brand.name,
      );
      if (name == null || name == brand.name) return;
      try {
        await repo.renameKitBrand(brand, name);
      } on DuplicateKitBrandException {
        messenger.showSnackBar(
          SnackBar(content: Text('Une autre marque s’appelle déjà « $name ».')),
        );
      }
    }

    Future<void> delete(KitBrand brand) async {
      final used = kitCount(brand);
      final yes = await showConfirmDialog(
        context,
        title: 'Supprimer la marque ${brand.name} ?',
        message: used == 0
            ? 'Aucune maquette n’utilise cette marque.'
            : '${plural(used, 'maquette')} '
                  '${used > 1 ? 'utilisent' : 'utilise'} cette marque : '
                  '${used > 1 ? 'elles n’auront' : 'elle n’aura'} plus de '
                  'marque.',
        confirmLabel: 'Supprimer',
      );
      if (!yes) return;
      await repo.deleteKitBrand(brand);
      messenger.showSnackBar(
        SnackBar(content: Text('Marque ${brand.name} supprimée')),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Marques de maquettes'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
                child: Center(
                  child: SizedBox(
                    width: 640,
                    child: ManagePanel(
                      title: plural(brands.length, 'marque'),
                      footer: Align(
                        alignment: Alignment.centerLeft,
                        child: SwatchButton(
                          label: 'Ajouter une marque',
                          icon: Icons.add,
                          onPressed: add,
                        ),
                      ),
                      children: [
                        for (final brand in brands)
                          ManageTile(
                            title: brand.name,
                            subtitle: kitCount(brand) == 0
                                ? 'Aucune maquette'
                                : plural(kitCount(brand), 'maquette'),
                            onRename: () => rename(brand),
                            onDelete: () => delete(brand),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
