import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show BuildStep, ManualPage, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/pill_button.dart';
import '../kits/kit_repository.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import 'step_repository.dart';
import 'zone_editor.dart';

/// "Découpage des étapes" (screen 2b): one zone per step on the manual
/// pages, drawn and corrected by hand.
class StepsScreen extends ConsumerStatefulWidget {
  const StepsScreen({super.key, required this.kitId, this.initialPageId});

  final int kitId;
  final int? initialPageId;

  @override
  ConsumerState<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends ConsumerState<StepsScreen> {
  late int? _pageId = widget.initialPageId;
  int? _selectedZoneId;
  StepTool _tool = StepTool.draw;

  /// Step getting a zone on another page (a step over two pages).
  int? _addZoneTo;

  StepRepository get _repo => ref.read(stepRepositoryProvider);

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  static String _pagesText(List<int> numbers) {
    if (numbers.isEmpty) return 'aucune page';
    if (numbers.length == 1) return 'page ${numbers.single}';
    final head = numbers.sublist(0, numbers.length - 1).join(', ');
    return 'pages $head et ${numbers.last}';
  }

  Future<void> _create(
    ManualPage page,
    ZoneRect rect,
    List<StepWithZones> steps,
  ) async {
    final target = _addZoneTo;
    if (target != null) {
      final number = steps.where((s) => s.step.id == target).firstOrNull;
      try {
        final zoneId = await _repo.addZone(target, page.id, rect);
        setState(() {
          _addZoneTo = null;
          _selectedZoneId = zoneId;
        });
        _snack('Zone ajoutée à l’étape ${number?.step.number ?? ''}');
      } on ZoneExistsException {
        _snack(
          'L’étape ${number?.step.number ?? ''} a déjà une zone sur cette '
          'page : agrandissez-la plutôt.',
        );
      }
      return;
    }
    final zoneId = await _repo.addStep(widget.kitId, page.id, rect);
    setState(() => _selectedZoneId = zoneId);
  }

  Future<void> _merge(
    StepZone selected,
    StepZone target,
    List<StepWithZones> steps,
  ) async {
    BuildStep stepOf(StepZone z) =>
        steps.firstWhere((s) => s.step.id == z.stepId).step;
    final a = stepOf(selected), b = stepOf(target);
    final (keep, other) = a.number < b.number ? (a, b) : (b, a);
    await _repo.mergeSteps(keep, other);
    setState(() => _selectedZoneId = null);
    _snack('Étapes ${keep.number} et ${other.number} fusionnées');
  }

  Future<void> _deleteSelected(StepZone zone) async {
    await _repo.deleteZone(zone);
    setState(() => _selectedZoneId = null);
  }

  Future<void> _changeNumber(BuildStep step, int count) async {
    final controller = TextEditingController(text: '${step.number}');
    final number = await showDialog<int>(
      context: context,
      builder: (context) {
        void submit() =>
            Navigator.pop(context, int.tryParse(controller.text.trim()));
        return AlertDialog(
          title: Text('Numéro de l’étape ${step.number}'),
          content: SizedBox(
            width: 320,
            child: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: 'De 1 à $count'),
              onSubmitted: (_) => submit(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(onPressed: submit, child: const Text('Valider')),
          ],
        );
      },
    );
    // Disposed after the dialog's closing animation.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (number == null || number == step.number) return;
    if (number < 1 || number > count) {
      _snack('Choisissez un numéro de 1 à $count.');
      return;
    }
    await _repo.setNumber(step, number);
  }

  Future<void> _deleteStep(BuildStep step) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer l’étape ${step.number} ?',
      message:
          'Ses zones seront supprimées et les étapes suivantes '
          'renumérotées.',
      confirmLabel: 'Supprimer',
    );
    if (!yes) return;
    await _repo.deleteStep(step);
    setState(() => _selectedZoneId = null);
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
    final steps =
        ref.watch(stepsProvider(widget.kitId)).value ?? const <StepWithZones>[];
    final store = ref.watch(photoStoreProvider).value;

    final page =
        pages.where((p) => p.id == _pageId).firstOrNull ?? pages.firstOrNull;
    final pageIndex = page == null ? -1 : pages.indexOf(page);
    final pageNumbers = {for (final p in pages) p.id: p.pageNumber};
    final zones = <NumberedZone>[
      for (final s in steps)
        for (final z in s.zones)
          if (z.pageId == page?.id) (zone: z, number: s.step.number),
    ];
    final selected = [for (final s in steps) ...s.zones]
        .where((z) => z.id == _selectedZoneId)
        .firstOrNull;
    final pending = steps.where((s) => s.step.id == _addZoneTo).firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (kit != null)
              KitHeader(kit: kit, current: '2 Notice · découpage'),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _toolbar(pages, pageIndex, selected, steps),
                          const SizedBox(height: 10),
                          if (pending != null)
                            _banner(
                              'Tracez la zone de l’étape '
                              '${pending.step.number} sur cette page.',
                            )
                          else
                            Text(
                              switch (_tool) {
                                StepTool.draw =>
                                  'Glissez pour tracer une étape. Touchez une '
                                      'zone pour la sélectionner, puis tirez-la '
                                      'ou tirez ses coins.',
                                StepTool.merge =>
                                  'Sélectionnez une zone, puis touchez l’étape '
                                      'à fusionner avec elle.',
                                StepTool.cut =>
                                  'Sélectionnez une zone, puis tracez un trait '
                                      'à travers : horizontal ou vertical.',
                              },
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: page == null || store == null
                                  ? const Center(
                                      child: Text(
                                        'Importez d’abord les pages de la '
                                        'notice.',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: ZoneEditor(
                                        key: ValueKey(page.id),
                                        page: page,
                                        store: store,
                                        zones: zones,
                                        selectedZoneId: _selectedZoneId,
                                        tool: _tool,
                                        onSelect: (z) => setState(
                                          () => _selectedZoneId = z?.id,
                                        ),
                                        onCreate: (r) =>
                                            _create(page, r, steps),
                                        onChange: (z, r) =>
                                            _repo.updateZone(z.id, r),
                                        onMerge: (target) =>
                                            _merge(selected!, target, steps),
                                        onCut:
                                            (
                                              z, {
                                              required horizontal,
                                              required at,
                                            }) => _repo.splitZone(
                                              z,
                                              horizontal: horizontal,
                                              at: at,
                                            ),
                                        onHint: _snack,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    child: _stepsPanel(steps, pageNumbers, selected),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _banner(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.toCheck,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.toCheckText),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _addZoneTo = null),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(
    List<ManualPage> pages,
    int index,
    StepZone? selected,
    List<StepWithZones> steps,
  ) {
    void goTo(int i) => setState(() {
      _pageId = pages[i].id;
      _selectedZoneId = null;
    });
    return Row(
      children: [
        IconButton(
          onPressed: index > 0 ? () => goTo(index - 1) : null,
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Page précédente',
        ),
        Text.rich(
          TextSpan(
            text: index < 0 ? 'Aucune page' : 'Page ${index + 1} ',
            style: Theme.of(context).textTheme.headlineSmall,
            children: [
              if (index >= 0)
                TextSpan(
                  text: 'sur ${pages.length}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          onPressed: index >= 0 && index < pages.length - 1
              ? () => goTo(index + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Page suivante',
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (tool, label) in [
                (StepTool.draw, 'Tracer une zone'),
                (StepTool.merge, 'Fusionner'),
                (StepTool.cut, 'Couper'),
              ])
                PillButton(
                  label: label,
                  selected: _tool == tool,
                  onTap: () => setState(() => _tool = tool),
                ),
              // A step that fills the whole page, in one touch.
              OutlinedButton.icon(
                onPressed: index < 0
                    ? null
                    : () => _create(pages[index], (
                        left: 0,
                        top: 0,
                        width: 1,
                        height: 1,
                      ), steps),
                icon: const Icon(Icons.crop_free),
                label: const Text('Toute la page'),
              ),
              OutlinedButton.icon(
                onPressed: selected == null
                    ? null
                    : () => _deleteSelected(selected),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Supprimer'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepsPanel(
    List<StepWithZones> steps,
    Map<int, int> pageNumbers,
    StepZone? selected,
  ) {
    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Étapes de la notice',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              steps.isEmpty
                  ? 'Aucune étape pour l’instant'
                  : plural(steps.length, 'étape'),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  for (final s in steps)
                    _StepTile(
                      step: s.step,
                      pagesText: _pagesText(
                        [for (final z in s.zones) ?pageNumbers[z.pageId]]
                          ..sort(),
                      ),
                      selected: selected?.stepId == s.step.id,
                      onTap: () {
                        final zone = s.zones.firstOrNull;
                        if (zone == null) return;
                        setState(() {
                          _pageId = zone.pageId;
                          _selectedZoneId = zone.id;
                        });
                      },
                      onChangeNumber: () => _changeNumber(s.step, steps.length),
                      onAddZone: () {
                        setState(() {
                          _addZoneTo = s.step.id;
                          _tool = StepTool.draw;
                        });
                        _snack(
                          'Allez sur l’autre page de l’étape '
                          '${s.step.number} et tracez sa zone.',
                        );
                      },
                      onDelete: () => _deleteStep(s.step),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Une étape sur deux pages : menu ⋮ de l’étape, « Ajouter une '
              'zone sur une autre page ».',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      'Découpage enregistré : ${plural(steps.length, 'étape')}',
                    ),
                  ),
                );
              },
              child: const Text('Valider le découpage'),
            ),
          ],
        ),
      ),
    );
  }
}

enum _StepAction { number, addZone, delete }

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.step,
    required this.pagesText,
    required this.selected,
    required this.onTap,
    required this.onChangeNumber,
    required this.onAddZone,
    required this.onDelete,
  });

  final BuildStep step;
  final String pagesText;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onChangeNumber;
  final VoidCallback onAddZone;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFFDF4EC) : const Color(0xFFF7F5F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: selected
              ? const BorderSide(color: AppColors.accent, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Étape ${step.number}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  pagesText,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                PopupMenuButton<_StepAction>(
                  tooltip: 'Actions de l’étape',
                  onSelected: (action) => switch (action) {
                    _StepAction.number => onChangeNumber(),
                    _StepAction.addZone => onAddZone(),
                    _StepAction.delete => onDelete(),
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _StepAction.number,
                      child: Text('Changer le numéro'),
                    ),
                    PopupMenuItem(
                      value: _StepAction.addZone,
                      child: Text('Ajouter une zone sur une autre page'),
                    ),
                    PopupMenuItem(
                      value: _StepAction.delete,
                      child: Text(
                        'Supprimer l’étape',
                        style: TextStyle(color: AppColors.missingText),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
