import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/text_input_dialog.dart';
import 'catalog_repository.dart';

/// "Gérer le catalogue": rename or delete whole brands and ranges.
class CatalogManageScreen extends ConsumerStatefulWidget {
  const CatalogManageScreen({super.key});

  @override
  ConsumerState<CatalogManageScreen> createState() =>
      _CatalogManageScreenState();
}

/// Counts shown under a brand or a range.
class _Counts {
  final ranges = <String>{};
  int paints = 0;
  int pots = 0;

  void add(CatalogEntry entry) {
    ranges.add(entry.paint.range);
    paints++;
    pots += entry.stock?.potCount ?? 0;
  }

  String describe({bool withRanges = false}) => [
    if (withRanges) plural(ranges.length, 'gamme'),
    plural(paints, 'référence'),
    if (pots > 0) '${plural(pots, 'pot')} en stock',
  ].join(' · ');

  /// What a deletion takes with it, for the confirmation message.
  String deletionNote() {
    final stock = pots > 0
        ? ', ainsi que ${plural(pots, 'pot')} de votre stock et les lignes '
              'correspondantes de la liste d’achats'
        : '';
    return '${plural(paints, 'référence')} '
        '${paints > 1 ? 'seront supprimées' : 'sera supprimée'} '
        'du catalogue$stock.';
  }
}

class _CatalogManageScreenState extends ConsumerState<CatalogManageScreen> {
  int? _brandId;

  CatalogRepository get _repo => ref.read(catalogRepositoryProvider);

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  static const _inUse =
      'Une de ces peintures est utilisée dans la palette d’une maquette : '
      'changez d’abord la peinture de cette pastille.';

  Future<void> _addBrand() async {
    final name = await showTextInputDialog(
      context,
      title: 'Ajouter une marque',
      label: 'Nom de la marque',
      confirmLabel: 'Ajouter',
    );
    if (name == null) return;
    final id = await _repo.addBrand(name);
    setState(() => _brandId = id);
  }

  Future<void> _renameBrand(Brand brand) async {
    final name = await showTextInputDialog(
      context,
      title: 'Renommer la marque',
      label: 'Nom de la marque',
      confirmLabel: 'Renommer',
      initialValue: brand.name,
    );
    if (name == null || name == brand.name) return;
    try {
      await _repo.renameBrand(brand.id, name);
    } on DuplicateNameException {
      _snack('Une autre marque s’appelle déjà « $name ».');
    }
  }

  Future<void> _deleteBrand(Brand brand, _Counts counts) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer la marque ${brand.name} ?',
      message: counts.paints == 0
          ? 'Cette marque n’a aucune référence.'
          : 'Toutes ses gammes et ${counts.deletionNote()}',
      confirmLabel: 'Supprimer',
    );
    if (!yes) return;
    try {
      await _repo.deleteBrand(brand.id);
      setState(() => _brandId = null);
      _snack('Marque ${brand.name} supprimée');
    } on PaintInUseException {
      _snack(_inUse);
    }
  }

  Future<void> _renameRange(Brand brand, String range) async {
    final name = await showTextInputDialog(
      context,
      title: 'Renommer la gamme',
      label: 'Nom de la gamme',
      confirmLabel: 'Renommer',
      initialValue: range,
    );
    if (name == null || name == range) return;
    try {
      await _repo.renameRange(brand.id, range, name);
    } on DuplicateNameException {
      _snack('${brand.name} a déjà une gamme « $name ».');
    }
  }

  Future<void> _deleteRange(Brand brand, String range, _Counts counts) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer la gamme $range ?',
      message: counts.deletionNote(),
      confirmLabel: 'Supprimer',
    );
    if (!yes) return;
    try {
      await _repo.deleteRange(brand.id, range);
      _snack('Gamme ${brand.name} $range supprimée');
    } on PaintInUseException {
      _snack(_inUse);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brands = ref.watch(brandsProvider).value ?? const <Brand>[];
    final catalog = ref.watch(catalogProvider).value ?? const [];

    final brandCounts = {for (final b in brands) b.id: _Counts()};
    for (final entry in catalog) {
      brandCounts[entry.brand.id]?.add(entry);
    }
    final selected =
        brands.where((b) => b.id == _brandId).firstOrNull ?? brands.firstOrNull;
    final rangeCounts = <String, _Counts>{};
    for (final entry in catalog.where((e) => e.brand.id == selected?.id)) {
      rangeCounts.putIfAbsent(entry.paint.range, _Counts.new).add(entry);
    }
    final ranges = rangeCounts.keys.toList()..sort();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Gérer le catalogue'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _Panel(
                        title: 'Marques',
                        footer: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _addBrand,
                            icon: const Icon(Icons.add),
                            label: const Text('Ajouter une marque'),
                          ),
                        ),
                        children: [
                          for (final brand in brands)
                            _ManageTile(
                              title: brand.name,
                              subtitle: brandCounts[brand.id]!.describe(
                                withRanges: true,
                              ),
                              selected: brand.id == selected?.id,
                              onTap: () => setState(() => _brandId = brand.id),
                              onRename: () => _renameBrand(brand),
                              onDelete: () =>
                                  _deleteBrand(brand, brandCounts[brand.id]!),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: _Panel(
                        title: selected == null
                            ? 'Gammes'
                            : 'Gammes ${selected.name}',
                        footer: const Text(
                          'Une nouvelle gamme se crée en ajoutant une '
                          'référence dans le catalogue.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        children: [
                          if (selected != null && ranges.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Aucune gamme pour cette marque.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          for (final range in ranges)
                            _ManageTile(
                              title: range,
                              subtitle: rangeCounts[range]!.describe(),
                              onRename: () => _renameRange(selected!, range),
                              onDelete: () => _deleteRange(
                                selected!,
                                range,
                                rangeCounts[range]!,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White card with a title, a scrolling list and a footer.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.children,
    required this.footer,
  });

  final String title;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Expanded(child: ListView(children: children)),
            const SizedBox(height: 8),
            footer,
          ],
        ),
      ),
    );
  }
}

enum _TileAction { rename, delete }

/// A brand or range line with a "⋮" menu (Renommer / Supprimer).
class _ManageTile extends StatelessWidget {
  const _ManageTile({
    required this.title,
    required this.subtitle,
    required this.onRename,
    required this.onDelete,
    this.selected = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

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
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onTap: onTap,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(subtitle),
          trailing: PopupMenuButton<_TileAction>(
            tooltip: 'Actions',
            onSelected: (action) => switch (action) {
              _TileAction.rename => onRename(),
              _TileAction.delete => onDelete(),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: _TileAction.rename, child: Text('Renommer')),
              PopupMenuItem(
                value: _TileAction.delete,
                child: Text(
                  'Supprimer',
                  style: TextStyle(color: AppColors.missingText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
