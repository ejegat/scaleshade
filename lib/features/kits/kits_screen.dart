import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/utils/text_search.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/section_page.dart';
import 'kit_brands_screen.dart';
import 'kit_form_screen.dart';
import 'kit_repository.dart';
import '../manual/manual_screen.dart';
import '../workbench/workbench_screen.dart';
import 'kit_widgets.dart';

/// Which kits a [KitsScreen] lists (ergonomics lot 9).
enum KitsScope {
  /// Rail entry "En cours": kits in preparation or in progress, and the
  /// finished ones behind a tab.
  started,

  /// Rail entry "Réserve": boxes bought but not started yet.
  stash,
}

/// List of Eric's kits, either the started ones or the box stash: the same
/// screen for both rail entries. Preparing a kit of the stash moves it to
/// "En cours" (its status changes, the lists follow).
class KitsScreen extends ConsumerStatefulWidget {
  const KitsScreen({super.key, required this.scope});

  final KitsScope scope;

  @override
  ConsumerState<KitsScreen> createState() => _KitsScreenState();
}

class _KitsScreenState extends ConsumerState<KitsScreen> {
  String _query = '';

  /// Status filter of "En cours"; null shows the started kits (in
  /// preparation or in progress).
  KitStatus? _status;

  bool get _isStash => widget.scope == KitsScope.stash;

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
            ? WorkbenchScreen(kitId: kit.id)
            : ManualScreen(kitId: kit.id),
      ),
    );
  }

  bool _inScope(Kit kit) => switch (widget.scope) {
    KitsScope.stash => kit.status == KitStatus.notStarted,
    KitsScope.started when _status == null =>
      kit.status == KitStatus.preparing || kit.status == KitStatus.inProgress,
    KitsScope.started => kit.status == _status,
  };

  @override
  Widget build(BuildContext context) {
    final kits = ref.watch(kitsProvider);
    final all = kits.value ?? const <Kit>[];
    int count(KitStatus s) => all.where((k) => k.status == s).length;
    final inProgress = count(KitStatus.inProgress);
    final preparing = count(KitStatus.preparing);
    final stash = count(KitStatus.notStarted);
    final finished = count(KitStatus.finished);
    final inScope = all.where(_inScope).toList();

    final visible = inScope
        .where(
          (k) => matchesSearch(_query, [k.name, k.manufacturer, k.reference]),
        )
        .toList();

    FilterOption<KitStatus?> filter(String label, KitStatus? status, int n) =>
        FilterOption(status, '$label ($n)');

    final brandsButton = UnderlineButton(
      label: 'Gérer les marques',
      icon: Icons.tune,
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const KitBrandsScreen(),
        ),
      ),
    );

    return SectionPage(
      title: _isStash ? 'Réserve' : 'En cours',
      subtitle: !kits.hasValue
          ? null
          : _isStash
          ? '${plural(stash, 'boîte')} pas encore commencée'
                '${stash > 1 ? 's' : ''}'
          : '$inProgress en cours · $preparing en préparation · '
                '$finished terminée${finished > 1 ? 's' : ''}',
      // A kit is added when its box is bought: from the stash.
      action: _isStash
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                brandsButton,
                const SizedBox(width: NuancierMetrics.gapL),
                SwatchButton(
                  label: 'Maquette',
                  icon: Icons.add,
                  onPressed: _openForm,
                ),
              ],
            )
          : brandsButton,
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
          if (!_isStash) ...[
            const SizedBox(height: NuancierMetrics.gapM),
            FilterGroup(
              title: 'Statut',
              child: FilterTabs<KitStatus?>(
                options: [
                  filter('Commencées', null, inProgress + preparing),
                  filter('En préparation', KitStatus.preparing, preparing),
                  filter('Terminées', KitStatus.finished, finished),
                ],
                selected: _status,
                onSelected: (status) => setState(() => _status = status),
              ),
            ),
          ],
          const SizedBox(height: NuancierMetrics.gapL),
          Expanded(
            child: switch (kits) {
              AsyncValue(hasValue: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when inScope.isEmpty => ComingSoon(
                icon: _isStash
                    ? Icons.inventory_2_outlined
                    : Icons.view_in_ar_outlined,
                message: switch ((widget.scope, _status)) {
                  (KitsScope.stash, _) =>
                    'Aucune boîte en réserve.\n'
                        'Touchez « Maquette » dès l’achat d’une boîte.',
                  (KitsScope.started, KitStatus.finished) =>
                    'Aucune maquette terminée pour l’instant.',
                  (KitsScope.started, KitStatus.preparing) =>
                    'Aucune maquette en préparation.',
                  _ =>
                    'Aucune maquette commencée.\n'
                        'Ouvrez une boîte de la Réserve et touchez '
                        '« Préparer la maquette » : elle arrivera ici.',
                },
              ),
              _ => _KitsTable(
                visible,
                onOpen: _openManual,
                hint: _isStash
                    ? 'Touchez une boîte pour ouvrir sa notice et la '
                          'préparer : elle passera dans « En cours ».'
                    : 'Touchez une maquette pour la reprendre (en cours) '
                          'ou ouvrir sa notice ; sa fiche est dans l’onglet '
                          '« 1 Fiche ».',
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _KitsTable extends StatelessWidget {
  const _KitsTable(this.kits, {required this.onOpen, required this.hint});

  final List<Kit> kits;
  final void Function(Kit kit) onOpen;

  /// Footer line when the table is not empty.
  final String hint;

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
      footer: TableHint(kits.isEmpty ? 'Aucune maquette ne correspond.' : hint),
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
