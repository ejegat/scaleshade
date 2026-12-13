import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../kits/preparation.dart';
import '../../core/database/app_database.dart'
    show BuildStep, ManualPage, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../kits/kit_repository.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import '../reading/marker_reader.dart';
import '../reading/step_reading.dart';
import '../palette/scheme.dart';
import '../reading/step_reading_dialogs.dart';
import 'marking_steps.dart';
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

  /// A reading shown for comparison over a manual already cut by hand.
  StepReadingResult? _preview;

  /// Reads the step numbers of the manual, then proposes the steps (or
  /// shows them for comparison when the manual is already cut by hand).
  Future<void> _readSteps(
    List<ManualPage> pages,
    List<StepWithZones> steps,
  ) async {
    final kit = ref
        .read(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final result = await runStepReading(
      context,
      ref,
      pages,
      profile: StepMarkerProfile.forManufacturer(kit?.manufacturer ?? ''),
    );
    if (result == null || !mounted) return;
    final own = await _repo.hasOwnSteps(widget.kitId);
    if (!mounted) return;
    final choice = await showReadingSummary(
      context,
      result,
      hasOwnSteps: own,
      currentSteps: steps.length,
    );
    if (!mounted) return;
    switch (choice) {
      case ReadingChoice.apply:
        final count = await _repo.replaceWithProposedSteps(
          widget.kitId,
          result.stepsByPageId,
        );
        setState(() {
          _preview = null;
          _selectedZoneId = null;
        });
        _snack(
          '${count == 1 ? '1 étape proposée' : '$count étapes proposées'} : vérifiez chaque zone.',
        );
      case ReadingChoice.preview:
        setState(() => _preview = result);
      case null:
        break;
    }
  }

  /// Zones of the reading on [page], for the preview, each with the number
  /// of Eric's step it covers.
  List<PreviewZone> _previewZones(ManualPage? page, List<StepWithZones> steps) {
    final preview = _preview;
    if (preview == null || page == null) return const [];
    final index = preview.pageIds.indexOf(page.id);
    return [
      for (final step in preview.plan.steps)
        if (step.zones[index] case final rect?)
          (
            rect: rect,
            number: step.number,
            own: _ownStepUnder(page.id, rect, steps),
          ),
    ];
  }

  /// Number of Eric's step whose zone on the page mostly overlaps [rect].
  int? _ownStepUnder(int pageId, ZoneRect rect, List<StepWithZones> steps) {
    double area(double l, double t, double r, double b) =>
        math.max(0, r - l) * math.max(0, b - t);
    int? best;
    var bestShare = 0.5;
    for (final s in steps) {
      for (final z in s.zones) {
        if (z.pageId != pageId) continue;
        final common = area(
          math.max(rect.left, z.left),
          math.max(rect.top, z.top),
          math.min(rect.left + rect.width, z.left + z.width),
          math.min(rect.top + rect.height, z.top + z.height),
        );
        final share =
            common / math.min(rect.width * rect.height, z.width * z.height);
        if (share > bestShare) {
          bestShare = share;
          best = s.step.number;
        }
      }
    }
    return best;
  }

  /// The reading numbers some steps differently from Eric's cutting.
  bool _previewDiffers(List<StepWithZones> steps) {
    final preview = _preview;
    if (preview == null) return false;
    for (final step in preview.plan.steps) {
      for (final MapEntry(key: index, value: rect) in step.zones.entries) {
        final own = _ownStepUnder(preview.pageIds[index], rect, steps);
        if (own != null && own != step.number) return true;
      }
    }
    return false;
  }

  /// Touching a proposed zone accepts it: it becomes Eric's.
  Future<void> _select(StepZone? zone, List<StepWithZones> steps) async {
    setState(() => _selectedZoneId = zone?.id);
    if (zone == null || !zone.isProposed) return;
    await _repo.acceptProposed(widget.kitId, stepId: zone.stepId);
    final number = steps
        .where((s) => s.step.id == zone.stepId)
        .firstOrNull
        ?.step
        .number;
    _snack('Étape ${number ?? ''} vérifiée.');
  }

  StepRepository get _repo => ref.read(stepRepositoryProvider);

  /// Marking step of each marking page (brick 10), kept from the last build.
  Map<int, BuildStep> _markingByPage = const {};

  bool _isMarking(int pageId) => _markingByPage.containsKey(pageId);

  static const _markingRefusal =
      'C’est une page de marquage : elle n’a pas de zones d’étape. Passez-la '
      'sur « Étapes » pour en tracer.';

  /// Eric chooses what the page is (brick 10): steps, final marking of a
  /// scheme, or anything else (cover, colour table).
  Future<void> _setPageKind(
    ManualPage page,
    _PageKind kind,
    _PageKind current, {
    required List<String> schemes,
    required String? activeScheme,
  }) async {
    if (kind == current) return;
    final marking = ref.read(markingRepositoryProvider);
    switch (kind) {
      case _PageKind.marking:
        try {
          await marking.setPageMarking(
            widget.kitId,
            page.id,
            scheme: schemes.contains(activeScheme)
                ? activeScheme
                : schemes.firstOrNull,
          );
        } on PageHasStepsException {
          _snack(
            'Cette page a des zones d’étape : supprimez-les d’abord pour en '
            'faire une page de marquage.',
          );
        }
      case _PageKind.steps:
        await marking.clearPageMarking(widget.kitId, page.id);
        setState(() => _tool = StepTool.draw);
        _snack('Tracez les étapes sur la page.');
      case _PageKind.other:
        if (current == _PageKind.steps) {
          _snack('Cette page a des zones d’étape : supprimez-les d’abord.');
          return;
        }
        await marking.clearPageMarking(widget.kitId, page.id);
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showNotice(text);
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
    if (_isMarking(page.id)) {
      _snack(_markingRefusal);
      return;
    }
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
      } on MarkingPageException {
        _snack(_markingRefusal);
      } on ZoneExistsException {
        _snack(
          'L’étape ${number?.step.number ?? ''} a déjà une zone sur cette '
          'page : agrandissez-la plutôt.',
        );
      }
      return;
    }
    final added = await _repo.addStep(widget.kitId, page.id, rect);
    if (!mounted) return;
    setState(() => _selectedZoneId = added.zoneId);
    if (added.shifted) {
      _snack(
        'Étape ${added.number} créée à sa place : les suivantes sont '
        'décalées d’un numéro.',
      );
    }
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
    // The shared dialog owns its text controller, so it outlives the
    // closing animation.
    final text = await showTextInputDialog(
      context,
      title: 'Numéro de l’étape ${step.number}',
      label: 'De 1 à $count',
      initialValue: '${step.number}',
      digitsOnly: true,
    );
    if (!mounted || text == null) return;
    final number = int.tryParse(text);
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
    final markingSteps =
        ref.watch(markingStepsProvider(widget.kitId)).value ??
        const <StepWithZones>[];
    final resolved = ref.watch(resolvedSchemeProvider(widget.kitId));
    _markingByPage = {
      for (final s in markingSteps)
        for (final z in s.zones) z.pageId: s.step,
    };

    final page =
        pages.where((p) => p.id == _pageId).firstOrNull ?? pages.firstOrNull;
    final pageIndex = page == null ? -1 : pages.indexOf(page);
    final pageNumbers = {for (final p in pages) p.id: p.pageNumber};
    final zones = <EditorZone>[
      for (final s in steps)
        for (final z in s.zones)
          if (z.pageId == page?.id)
            (
              id: z.id,
              rect: (
                left: z.left,
                top: z.top,
                width: z.width,
                height: z.height,
              ),
              label: z.isProposed
                  ? 'Étape ${s.step.number} · à vérifier'
                  : 'Étape ${s.step.number}',
              proposed: z.isProposed,
              group: z.stepId,
            ),
    ];
    final allZones = {
      for (final s in steps)
        for (final z in s.zones) z.id: z,
    };
    final selected = allZones[_selectedZoneId];
    final pending = steps.where((s) => s.step.id == _addZoneTo).firstOrNull;
    final proposed = steps
        .where((s) => s.zones.any((z) => z.isProposed))
        .length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (kit != null) KitHeader(kit: kit, current: PrepStep.steps),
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
                          if (page != null) ...[
                            const SizedBox(height: 6),
                            _pageBlock(
                              page,
                              steps,
                              schemes: markingSchemes(
                                resolved?.schemes ?? const [],
                              ),
                              activeScheme: resolved?.scheme,
                            ),
                          ],
                          const SizedBox(height: 10),
                          if (page != null && _isMarking(page.id))
                            _markingBanner(_markingByPage[page.id]!, steps)
                          else if (pending != null)
                            _banner(
                              'Tracez la zone de l’étape '
                              '${pending.step.number} sur cette page.',
                            )
                          else if (_preview != null)
                            _infoBanner(
                              'Aperçu de la lecture en pointillé bleu : votre '
                              'découpage n’est pas modifié.'
                              '${_previewDiffers(steps) ? ' Les numéros lus '
                                        'diffèrent des vôtres : une étape de '
                                        'la notice n’a peut-être pas de '
                                        'numéro imprimé.' : ''}',
                              action: 'Masquer',
                              onAction: () => setState(() => _preview = null),
                              neutral: true,
                            )
                          else if (proposed > 0)
                            _infoBanner(
                              '${proposed == 1 ? '1 étape proposée' : '$proposed étapes proposées'} par la '
                              'lecture, à vérifier : touchez une zone pour la '
                              'valider, ou corrigez-la.',
                              action: 'Tout valider',
                              onAction: () =>
                                  _repo.acceptProposed(widget.kitId),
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
                                        onSelect: (id) =>
                                            _select(allZones[id], steps),
                                        previewZones: _previewZones(
                                          page,
                                          steps,
                                        ),
                                        onCreate: (r) =>
                                            _create(page, r, steps),
                                        onChange: (id, r) =>
                                            _repo.updateZone(id, r),
                                        onMerge: (id) => _merge(
                                          selected!,
                                          allZones[id]!,
                                          steps,
                                        ),
                                        onCut:
                                            (
                                              id, {
                                              required horizontal,
                                              required at,
                                            }) => _repo.splitZone(
                                              allZones[id]!,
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
                    child: _stepsPanel(
                      steps,
                      pageNumbers,
                      selected,
                      pages,
                      page: page,
                      markingSteps: markingSteps,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A message about the reading. [neutral] for plain information (the
  /// preview); otherwise "à vérifier" colours, for zones awaiting a check.
  Widget _infoBanner(
    String text, {
    required String action,
    required VoidCallback onAction,
    bool neutral = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: neutral ? AppColors.surface : AppColors.toCheck,
        border: neutral ? Border.all(color: AppColors.border) : null,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Row(
        children: [
          if (neutral) ...[
            const Icon(
              Icons.info_outline,
              size: 20,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: neutral ? AppColors.text : AppColors.toCheckText,
              ),
            ),
          ),
          UnderlineButton(label: action, onPressed: onAction),
        ],
      ),
    );
  }

  /// On a marking page: the whole page is the final marking.
  Widget _markingBanner(BuildStep step, List<StepWithZones> steps) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Toute la page fait partie de l’étape « ${markingName(step.scheme)} », '
              'qui vient après le montage'
              '${steps.isEmpty ? '' : ' (après l’étape ${steps.length})'}. '
              'Rien à tracer ici : les décalques s’y poseront à l’écran '
              'Pastilles, outil Décal.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.toCheck,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.toCheckText),
            ),
          ),
          UnderlineButton(
            label: 'Annuler',
            onPressed: () => setState(() => _addZoneTo = null),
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
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppColors.textSecondary),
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
        // Nothing to draw on a marking page (brick 10).
        if (index >= 0 && _isMarking(pages[index].id))
          const Spacer()
        else
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: NuancierMetrics.gapL,
              runSpacing: NuancierMetrics.gapS,
              children: [
                FilterTabs<StepTool>(
                  options: const [
                    FilterOption(StepTool.draw, 'Tracer une zone'),
                    FilterOption(StepTool.merge, 'Fusionner'),
                    FilterOption(StepTool.cut, 'Couper'),
                  ],
                  selected: _tool,
                  onSelected: (tool) => setState(() => _tool = tool),
                ),
                // A step that fills the whole page, in one touch.
                UnderlineButton(
                  label: 'Toute la page',
                  icon: Icons.crop_free,
                  onPressed: index < 0
                      ? null
                      : () => _create(pages[index], (
                          left: 0,
                          top: 0,
                          width: 1,
                          height: 1,
                        ), steps),
                ),
                UnderlineButton(
                  label: 'Supprimer',
                  icon: Icons.delete_outline,
                  destructive: true,
                  onPressed: selected == null
                      ? null
                      : () => _deleteSelected(selected),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// « Cette page » (brick 10), above the page: steps, final marking of a
  /// scheme, or anything else; the scheme of a marking page next to it.
  Widget _pageBlock(
    ManualPage page,
    List<StepWithZones> steps, {
    required List<String> schemes,
    required String? activeScheme,
  }) {
    final marking = _markingByPage[page.id];
    final hasZones = steps.any((s) => s.zones.any((z) => z.pageId == page.id));
    final kind = marking != null
        ? _PageKind.marking
        : hasZones
        ? _PageKind.steps
        : _PageKind.other;
    const label = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: NuancierMetrics.gapM,
      runSpacing: NuancierMetrics.gapS,
      children: [
        const Text('Cette page', style: label),
        FilterTabs<_PageKind>(
          options: const [
            FilterOption(_PageKind.steps, 'Étapes'),
            FilterOption(_PageKind.marking, 'Page de marquage'),
            FilterOption(_PageKind.other, 'Autre'),
          ],
          selected: kind,
          onSelected: (k) => _setPageKind(
            page,
            k,
            kind,
            schemes: schemes,
            activeScheme: activeScheme,
          ),
        ),
        if (marking != null) ...[
          const SizedBox(width: NuancierMetrics.gapL),
          const Text('Schéma', style: label),
          FilterTabs<String?>(
            options: [
              for (final s in {...schemes, ?marking.scheme}) FilterOption(s, s),
              const FilterOption(null, 'Tous'),
            ],
            selected: marking.scheme,
            onSelected: (scheme) => ref
                .read(markingRepositoryProvider)
                .setPageMarking(widget.kitId, page.id, scheme: scheme),
          ),
        ],
      ],
    );
  }

  /// No step yet: reading the step numbers is the quickest way to start.
  Widget _readInvitation(List<ManualPage> pages, List<StepWithZones> steps) {
    // Centred when it fits; scrolls when « Cette page » leaves less room.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: _readInvitationContent(pages, steps)),
        ),
      ),
    );
  }

  Widget _readInvitationContent(
    List<ManualPage> pages,
    List<StepWithZones> steps,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.document_scanner_outlined,
          size: 40,
          color: AppColors.textSecondary,
        ),
        const SizedBox(height: 12),
        Text(
          'Lecture des étapes',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Notices Platz / NuNu (numéros en case noire) et Revell '
          '(étapes encadrées) : la tablette lit les numéros d’étape et '
          'propose une zone par étape, à vérifier. Sinon, tracez les '
          'étapes à la main sur la page.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        SwatchButton(
          label: 'Lire les numéros d’étape',
          icon: Icons.document_scanner_outlined,
          onPressed: () => _readSteps(pages, steps),
        ),
      ],
    );
  }

  Widget _stepsPanel(
    List<StepWithZones> steps,
    Map<int, int> pageNumbers,
    StepZone? selected,
    List<ManualPage> pages, {
    required ManualPage? page,
    required List<StepWithZones> markingSteps,
  }) {
    final canRead = MlKitTextReader.isAvailable && pages.isNotEmpty;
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
              child: steps.isEmpty && canRead
                  ? _readInvitation(pages, steps)
                  : ListView(
                      children: [
                        for (final s in steps)
                          _StepTile(
                            title: 'Étape ${s.step.number}',
                            pagesText:
                                _pagesText(
                                  [
                                    for (final z in s.zones)
                                      ?pageNumbers[z.pageId],
                                  ]..sort(),
                                ) +
                                (s.zones.any((z) => z.isProposed)
                                    ? ' · à vérifier'
                                    : ''),
                            selected: selected?.stepId == s.step.id,
                            onTap: () {
                              final zone = s.zones.firstOrNull;
                              if (zone == null) return;
                              setState(() {
                                _pageId = zone.pageId;
                                _selectedZoneId = zone.id;
                              });
                            },
                            onChangeNumber: () =>
                                _changeNumber(s.step, steps.length),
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
                        // After the assembly, the final marking (brick 10).
                        if (markingSteps.isNotEmpty) ...[
                          const SizedBox(height: NuancierMetrics.gapM),
                          Text(
                            'Après le montage',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                        ],
                        for (final s in markingSteps)
                          _StepTile(
                            title: markingName(s.step.scheme),
                            pagesText: _pagesText(
                              [for (final z in s.zones) ?pageNumbers[z.pageId]]
                                ..sort(),
                            ),
                            selected: s.zones.any((z) => z.pageId == page?.id),
                            onTap: () => setState(() {
                              _pageId = s.zones.first.pageId;
                              _selectedZoneId = null;
                            }),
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
            if (canRead && steps.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: UnderlineButton(
                  label: 'Lire les numéros d’étape',
                  icon: Icons.document_scanner_outlined,
                  onPressed: () => _readSteps(pages, steps),
                ),
              ),
            ],
            const SizedBox(height: 12),
            // The main action once there is something to save; before,
            // reading the step numbers is.
            Builder(
              builder: (context) {
                void validate() {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  messenger.showNotice(
                    'Découpage enregistré : '
                    '${plural(steps.length, 'étape')}',
                  );
                }

                return steps.isEmpty
                    ? Center(
                        child: UnderlineButton(
                          label: 'Valider le découpage',
                          onPressed: validate,
                        ),
                      )
                    : SwatchButton(
                        label: 'Valider le découpage',
                        onPressed: validate,
                      );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// What a page of the manual is (brick 10).
enum _PageKind { steps, marking, other }

enum _StepAction { number, addZone, delete }

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.title,
    required this.pagesText,
    required this.selected,
    required this.onTap,
    this.onChangeNumber,
    this.onAddZone,
    this.onDelete,
  });

  final String title;
  final String pagesText;
  final bool selected;
  final VoidCallback onTap;

  /// Actions of an assembly step; a marking step (brick 10) has none: it is
  /// changed from « Cette page ».
  final VoidCallback? onChangeNumber;
  final VoidCallback? onAddZone;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return NuancierTile(
      selected: selected,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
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
            if (onChangeNumber == null)
              const SizedBox(width: 12, height: 48)
            else
              PopupMenuButton<_StepAction>(
                tooltip: 'Actions de l’étape',
                onSelected: (action) => switch (action) {
                  _StepAction.number => onChangeNumber?.call(),
                  _StepAction.addZone => onAddZone?.call(),
                  _StepAction.delete => onDelete?.call(),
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
    );
  }
}
