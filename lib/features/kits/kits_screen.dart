import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/text_search.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/section_page.dart';
import 'kit_brands_screen.dart';
import 'kit_form_screen.dart';
import 'kit_repository.dart';
import '../manual/manual_screen.dart';
import '../workbench/resume_screen.dart';
import 'kit_widgets.dart';

/// List of Eric's kits: in progress, box stash and finished.
class KitsScreen extends ConsumerStatefulWidget {
  const KitsScreen({super.key});

  @override
  ConsumerState<KitsScreen> createState() => _KitsScreenState();
}

class _KitsScreenState extends ConsumerState<KitsScreen> {
  String _query = '';

  /// Status filter; null shows all kits.
  KitStatus? _status;

  void _openForm() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const KitFormScreen(),
      ),
    );
  }

  /// A kit in progress opens on its resume screen, the others on their
  /// manual (preparation).
  void _openManual(Kit kit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => kit.status == KitStatus.inProgress
            ? ResumeScreen(kitId: kit.id)
            : ManualScreen(kitId: kit.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kits = ref.watch(kitsProvider);
    final all = kits.value ?? const <Kit>[];
    int count(KitStatus s) => all.where((k) => k.status == s).length;
    final inProgress = count(KitStatus.inProgress);
    final preparing = count(KitStatus.preparing);
    final stash = count(KitStatus.notStarted);
    final finished = count(KitStatus.finished);

    final visible = all
        .where(
          (k) =>
              (_status == null || k.status == _status) &&
              matchesSearch(_query, [k.name, k.manufacturer, k.reference]),
        )
        .toList();

    FilterOption<KitStatus?> filter(String label, KitStatus? status, int n) =>
        FilterOption(status, status == null ? label : '$label ($n)');

    return SectionPage(
      title: 'Maquettes',
      subtitle: kits.hasValue
          ? '$inProgress en cours · $preparing en préparation · '
                '$stash dans le stock de boîtes · '
                '$finished terminée${finished > 1 ? 's' : ''}'
          : null,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UnderlineButton(
            label: 'Gérer les marques',
            icon: Icons.tune,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => const KitBrandsScreen(),
              ),
            ),
          ),
          const SizedBox(width: NuancierMetrics.gapL),
          SwatchButton(
            label: 'Maquette',
            icon: Icons.add,
            onPressed: _openForm,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (text) => setState(() => _query = text),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Nom, marque ou référence',
            ),
          ),
          const SizedBox(height: NuancierMetrics.gapM),
          // Five filters do not fit beside the search field on the tablet.
          FilterGroup(
            title: 'Statut',
            child: FilterTabs<KitStatus?>(
              options: [
                filter('Toutes', null, all.length),
                filter('En cours', KitStatus.inProgress, inProgress),
                filter('En préparation', KitStatus.preparing, preparing),
                filter('Stock de boîtes', KitStatus.notStarted, stash),
                filter('Terminées', KitStatus.finished, finished),
              ],
              selected: _status,
              onSelected: (status) => setState(() => _status = status),
            ),
          ),
          const SizedBox(height: NuancierMetrics.gapL),
          Expanded(
            child: switch (kits) {
              AsyncValue(hasValue: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when all.isEmpty => const ComingSoon(
                icon: Icons.inventory_2_outlined,
                message:
                    'Aucune maquette pour l’instant.\n'
                    'Touchez « Maquette » dès l’achat d’une boîte.',
              ),
              _ => _KitsTable(visible, onOpen: _openManual),
            },
          ),
        ],
      ),
    );
  }
}

class _KitsTable extends StatelessWidget {
  const _KitsTable(this.kits, {required this.onOpen});

  final List<Kit> kits;
  final void Function(Kit kit) onOpen;

  @override
  Widget build(BuildContext context) {
    return ListTable(
      columns: const [
        TableColumn('Photo', width: 64),
        TableColumn('Nom'),
        TableColumn('Marque', width: 160),
        TableColumn('Référence', width: 140),
        TableColumn('Échelle', width: 90),
        TableColumn('Statut', width: 160),
      ],
      rowCount: kits.length,
      onRowTap: (i) => onOpen(kits[i]),
      footer: TableHint(
        kits.isEmpty
            ? 'Aucune maquette ne correspond.'
            : 'Touchez une maquette pour la reprendre (en cours) ou ouvrir '
                  'sa notice ; sa fiche est dans l’onglet « 1 Fiche ».',
      ),
      cellsOf: (i) {
        final kit = kits[i];
        return [
          Align(
            alignment: Alignment.centerLeft,
            child: KitPhoto(path: kit.photoPath, size: 44),
          ),
          Text(
            kit.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(kit.manufacturer, overflow: TextOverflow.ellipsis),
          Text(kit.reference, overflow: TextOverflow.ellipsis),
          Text(kit.scale),
          KitStatusChip(kit.status),
        ];
      },
    );
  }
}
