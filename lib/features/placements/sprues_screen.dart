import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage, Sprue;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/pill_button.dart';
import '../kits/kit_repository.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import '../reading/marker_reader.dart' show MlKitTextReader;
import '../reading/parts_plan_reading.dart';
import '../reading/step_reading_dialogs.dart' show runReading;
import '../steps/step_repository.dart' show ZoneRect;
import '../steps/zone_editor.dart';
import 'placement_repository.dart';
import 'plan_parts.dart';
import 'sprues_dialog.dart';

/// Preparation step "Grappes" (every maker): the sprues of the box, and the
/// page of the parts plan where each sprue can be drawn as a zone.
class SpruesScreen extends ConsumerStatefulWidget {
  const SpruesScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<SpruesScreen> createState() => _SpruesScreenState();
}

class _SpruesScreenState extends ConsumerState<SpruesScreen> {
  int? _selectedId;

  PlacementRepository get _repo => ref.read(placementRepositoryProvider);

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// A rectangle drawn on the plan: the zone of the selected sprue when it
  /// has none yet, else a new sprue.
  Future<void> _drawn(
    ManualPage page,
    ZoneRect rect,
    List<Sprue> sprues,
  ) async {
    final selected = sprues.where((s) => s.id == _selectedId).firstOrNull;
    if (selected != null && sprueZone(selected) == null) {
      await _repo.setSprueZone(selected.id, page.id, rect);
      _snack('Zone de ${sprueTitle(selected.name)} tracée.');
      return;
    }
    final id = await editSprue(
      context,
      ref,
      kitId: widget.kitId,
      sprues: sprues,
      pageId: page.id,
      zone: rect,
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }

  /// Reads the part numbers printed on the plan, shown to be checked.
  Future<void> _readPlan(ManualPage plan) async {
    final service = await ref.read(partsPlanReadingServiceProvider.future);
    if (!mounted) return;
    final numbers = await runReading(
      context,
      title: 'Lecture des numéros du plan',
      pageCount: 5,
      unit: 'Partie de la page',
      fallback: 'Les pièces restent à choisir à la pose des couleurs.',
      read: (reader, onProgress, isCancelled) => service.read(
        plan,
        reader: reader,
        onProgress: onProgress,
        isCancelled: isCancelled,
      ),
    );
    if (numbers == null || !mounted) return;
    final unused = numbers.where((n) => n.unused).length;
    _snack(
      numbers.isEmpty
          ? 'Aucun numéro de pièce lu sur cette page.'
          : '${plural(numbers.length, 'numéro')} lu${numbers.length > 1 ? 's' : ''}, '
                'dont $unused sur fond gris : vérifiez-les sur le plan.',
    );
  }

  Future<void> _add(List<Sprue> sprues) async {
    final id = await editSprue(
      context,
      ref,
      kitId: widget.kitId,
      sprues: sprues,
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }

  @override
  Widget build(BuildContext context) {
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final pages =
        ref.watch(manualPagesProvider(widget.kitId)).value ??
        const <ManualPage>[];
    final sprues =
        ref.watch(spruesProvider(widget.kitId)).value ?? const <Sprue>[];
    final store = ref.watch(photoStoreProvider).value;
    // Once the plan's parts are validated, they follow the sprue zones.
    ref.listen(spruesProvider(widget.kitId), (before, after) {
      if (before?.value != null && after.value != null) {
        ref.read(planPartsRepositoryProvider).refresh(widget.kitId);
      }
    });
    if (kit == null) return const Scaffold();
    final plan = pages.where((p) => p.id == kit.spruePlanPageId).firstOrNull;
    final reading = ref.watch(planReadingProvider(widget.kitId)).value;
    final planReading = reading?.pageId == plan?.id ? reading : null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: PrepStep.sprues),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: plan == null || store == null
                          ? _choosePlan(pages)
                          : _planView(plan, pages, sprues, store, planReading),
                    ),
                  ),
                  SizedBox(
                    width: 340,
                    child: _panel(sprues, plan, planReading),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Page buttons to mark the parts plan.
  Widget _pageChoice(List<ManualPage> pages, {int? current}) => Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.center,
    children: [
      for (final p in pages)
        PillButton(
          label: 'Page ${p.pageNumber}',
          selected: p.id == current,
          onTap: () => _repo.setSpruePlanPage(widget.kitId, p.id),
        ),
    ],
  );

  Widget _choosePlan(List<ManualPage> pages) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Plan des pièces',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              pages.isEmpty
                  ? 'Importez d’abord la notice (onglet « 2 Notice ») si elle '
                        'montre les grappes. Sinon, déclarez simplement les '
                        'grappes à droite.'
                  : 'Si la notice a une page qui montre les grappes, '
                        'choisissez-la : vous y tracerez chaque grappe. '
                        'Sinon, déclarez simplement les grappes à droite.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            _pageChoice(pages),
          ],
        ),
      ),
    );
  }

  Widget _planView(
    ManualPage plan,
    List<ManualPage> pages,
    List<Sprue> sprues,
    PhotoStore store,
    PlanReading? reading,
  ) {
    final zones = <EditorZone>[
      for (final s in sprues)
        if (s.pageId == plan.id)
          if (sprueZone(s) case final rect?)
            (
              id: s.id,
              rect: rect,
              label: sprueTitle(s.name),
              proposed: false,
              group: s.id,
            ),
    ];
    final selected = sprues.where((s) => s.id == _selectedId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Plan des pièces · page ${plan.pageNumber}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            PopupMenuButton<int?>(
              tooltip: 'Changer de page',
              onSelected: (id) => _repo.setSpruePlanPage(widget.kitId, id),
              itemBuilder: (_) => [
                for (final p in pages)
                  PopupMenuItem(
                    value: p.id,
                    child: Text('Page ${p.pageNumber}'),
                  ),
                const PopupMenuItem(value: null, child: Text('Pas de plan')),
              ],
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Changer de page'),
                    Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          selected != null && sprueZone(selected) == null
              ? 'Glissez pour tracer la zone de ${sprueTitle(selected.name)}.'
              : 'Glissez autour d’une grappe pour la déclarer. Touchez une '
                    'zone pour la sélectionner, puis tirez-la ou tirez ses '
                    'coins.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: ZoneEditor(
              key: ValueKey(plan.id),
              page: plan,
              store: store,
              zones: zones,
              selectedZoneId: _selectedId,
              tool: StepTool.draw,
              onSelect: (id) {
                // Touching the page outside the zones keeps the sprue
                // chosen in the list.
                if (id != null) setState(() => _selectedId = id);
              },
              onCreate: (rect) => _drawn(plan, rect, sprues),
              onChange: (id, rect) => _repo.setSprueZone(id, plan.id, rect),
              onHint: _snack,
              marks: [
                for (final (i, n) in (reading?.numbers ?? const []).indexed)
                  (id: i, rect: n.box, muted: n.unused),
              ],
              onMarkTap: reading == null
                  ? null
                  : (i) {
                      final n = reading.numbers[i];
                      ref
                          .read(planPartsRepositoryProvider)
                          .setUnused(widget.kitId, reading, i, !n.unused);
                      _snack(
                        n.unused
                            ? 'Pièce ${n.number} utilisée.'
                            : 'Pièce ${n.number} inutilisée (fond gris).',
                      );
                    },
            ),
          ),
        ),
      ],
    );
  }

  Widget _panel(List<Sprue> sprues, ManualPage? plan, PlanReading? reading) {
    final total = sprues.fold(0, (sum, s) => sum + s.partCount * s.copies);
    final selected = sprues.where((s) => s.id == _selectedId).firstOrNull;
    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Grappes de la boîte',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              sprues.isEmpty
                  ? 'Déclarez chaque grappe : sa lettre, ou un nom si la '
                        'notice n’en imprime pas, et son nombre de pièces.'
                  : '${plural(sprues.length, 'grappe')} · '
                        '${plural(total, 'pièce')}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  for (final sprue in sprues)
                    _SprueTile(
                      sprue: sprue,
                      selected: sprue.id == _selectedId,
                      showZone: plan != null,
                      onTap: () => setState(
                        () => _selectedId = sprue.id == _selectedId
                            ? null
                            : sprue.id,
                      ),
                      onEdit: () => editSprue(
                        context,
                        ref,
                        kitId: widget.kitId,
                        sprues: sprues,
                        sprue: sprue,
                      ),
                      onDelete: () => deleteSprueAsked(context, ref, sprue),
                    ),
                ],
              ),
            ),
            if (selected != null && sprueZone(selected) != null) ...[
              TextButton.icon(
                onPressed: () => _repo.setSprueZone(selected.id, null, null),
                style: TextButton.styleFrom(foregroundColor: AppColors.text),
                icon: const Icon(Icons.layers_clear_outlined),
                label: Text('Effacer la zone de ${sprueTitle(selected.name)}'),
              ),
              const SizedBox(height: 8),
            ],
            OutlinedButton.icon(
              onPressed: () => _add(sprues),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter une grappe'),
            ),
            if (plan != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              _planSection(plan, sprues, reading),
            ],
          ],
        ),
      ),
    );
  }

  /// The part numbers of the plan: read them, check them, validate.
  Widget _planSection(
    ManualPage plan,
    List<Sprue> sprues,
    PlanReading? reading,
  ) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    final canRead = MlKitTextReader.isAvailable;
    if (reading == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Si le plan imprime les numéros des pièces, la tablette peut les '
            'lire : chaque pièce rejoint la grappe dont la zone la contient, '
            'et celles sur fond gris sont marquées inutilisées.',
            style: secondary,
          ),
          if (canRead) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _readPlan(plan),
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Lire les numéros du plan'),
            ),
          ],
        ],
      );
    }
    final parts = planParts(reading.numbers, sprues, plan.id);
    final outside = parts.where((p) => p.sprue == null).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          [
            '${plural(parts.length, 'pièce')} sur le plan',
            '${reading.unused} inutilisée${reading.unused > 1 ? 's' : ''}',
            if (outside > 0) '$outside hors des grappes',
          ].join(' · '),
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Text(
          reading.validated
              ? 'Pièces enregistrées : elles suivent les zones des grappes. '
                    'Touchez un numéro pour le passer en inutilisé ou non.'
              : 'À vérifier : numéros lus en bleu, inutilisés en gris. '
                    'Touchez un numéro pour corriger, puis validez.',
          style: secondary,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (canRead)
              TextButton(
                onPressed: () => _readPlan(plan),
                style: TextButton.styleFrom(foregroundColor: AppColors.text),
                child: const Text('Relire'),
              ),
            const Spacer(),
            if (!reading.validated)
              FilledButton(
                onPressed: () async {
                  await ref
                      .read(planPartsRepositoryProvider)
                      .apply(widget.kitId);
                  if (!mounted) return;
                  _snack(
                    '${plural(parts.length, 'pièce')} enregistrée'
                    '${parts.length > 1 ? 's' : ''}.',
                  );
                },
                child: const Text('Valider les pièces'),
              ),
          ],
        ),
      ],
    );
  }
}

/// A sprue of the list: name, parts, copies and whether its zone is drawn.
class _SprueTile extends StatelessWidget {
  const _SprueTile({
    required this.sprue,
    required this.selected,
    required this.showZone,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Sprue sprue;
  final bool selected;
  final bool showZone;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final drawn = sprueZone(sprue) != null;
    return Material(
      color: selected ? AppColors.background : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? AppColors.accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.only(left: 12, right: 4),
        leading: CircleAvatar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.text,
          child: isLetterSprue(sprue.name)
              ? Text(
                  sprue.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                )
              : const Icon(Icons.grid_view, size: 20),
        ),
        title: Text(sprueTitle(sprue.name)),
        subtitle: Text(
          [
            plural(sprue.partCount, 'pièce'),
            if (sprue.copies > 1) '${sprue.copies} exemplaires',
            if (showZone) drawn ? 'zone tracée' : 'pas de zone',
          ].join(' · '),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Modifier ${sprueTitle(sprue.name)}',
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Supprimer ${sprueTitle(sprue.name)}',
            ),
          ],
        ),
      ),
    );
  }
}
