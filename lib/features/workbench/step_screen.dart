import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../../core/database/app_database.dart'
    show DecalSheet, DecalState, ManualPage, StepKind, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/labeled_switch.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/paint_tile.dart';
import '../kits/kit_repository.dart';
import '../manual/manual_repository.dart';
import '../manual/notes.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/decal_repository.dart';
import '../placements/placement_repository.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../placements/step_page_view.dart';
import '../steps/marking_steps.dart';
import '../steps/step_links.dart';
import '../steps/step_repository.dart';
import 'arrival_dialog.dart';
import 'decal_block.dart';
import 'finish_step.dart';
import '../shopping/purchase_list.dart';
import '../shopping/shopping_screen.dart' show openShoppingList;
import 'kit_progress.dart';
import 'pot_actions.dart';
import 'workbench_providers.dart';

/// Arrives on a step, any step (ergonomics lot 8): when some of its
/// colours are not ticked painted, asks first (screen 6). Returns once the
/// answers are saved; false when Eric closed the question without
/// answering. [alsoDone]: steps just finished, maybe not read back yet.
Future<bool> arriveAtStep(
  BuildContext context,
  WidgetRef ref,
  int kitId,
  int stepId, {
  Set<int> alsoDone = const {},
}) async {
  final progress = ref.read(kitProgressProvider(kitId));
  // A final marking (brick 10) has no colour of its own to check.
  if (!progress.steps.any((s) => s.step.id == stepId)) return true;
  // Colours painted before this step's assembly, and those to paint
  // after a step assembled into it and finished (lots 6 and 8).
  final unpainted = progress.dueOnArrival(stepId, alsoDone: alsoDone);
  if (unpainted.isEmpty) return true;
  final step = progress.steps.where((s) => s.step.id == stepId).firstOrNull;
  final painted = await showArrivalDialog(
    context,
    stepNumber: progress.numberOf(stepId),
    unpainted: unpainted,
    progress: progress,
    reviews: ref.read(swatchReviewsProvider(kitId)),
    kitId: kitId,
    step: step?.step,
  );
  if (painted == null) return false;
  if (painted.isNotEmpty) {
    await ref.read(placementRepositoryProvider).setPainted(painted, true);
  }
  return true;
}

/// Opens a step at the workbench, with the arrival question first.
///
/// Returns the step shown when Eric comes back (he may have gone on to the
/// next ones), so the planning chooses it (ergonomics lot 10); null when
/// the step was not opened.
Future<int?> openStep(
  BuildContext context,
  WidgetRef ref,
  int kitId,
  int stepId,
) async {
  if (!await arriveAtStep(context, ref, kitId, stepId)) return null;
  if (!context.mounted) return null;
  return Navigator.of(context).push<int>(
    MaterialPageRoute<int>(
      builder: (_) => StepScreen(kitId: kitId, stepId: stepId),
    ),
  );
}

/// Screen 7: the step being assembled, its colours to tick one by one, the
/// pots of these colours, its decals (brick 10c), and "Étape terminée".
/// The final markings of the active scheme come after the last step.
class StepScreen extends ConsumerStatefulWidget {
  const StepScreen({super.key, required this.kitId, required this.stepId});

  final int kitId;
  final int stepId;

  @override
  ConsumerState<StepScreen> createState() => _StepScreenState();
}

class _StepScreenState extends ConsumerState<StepScreen> {
  late int _stepId = widget.stepId;

  /// Page shown for a step over two pages; null for its first page.
  int? _pageId;
  bool _showNotes = true;
  bool _showOverlays = true;

  /// "Notes" on: the stylus writes on the page (lot 4), no colour is ticked
  /// by a touch meanwhile.
  bool _writing = false;
  NoteTool _noteTool = NoteTool.pen;
  Color _noteColor = notePenColors.first;
  late final _notes = NotesEditor(ref.read(manualRepositoryProvider));

  /// Colour whose pot actions are shown; null for the step's first colour.
  int? _potSwatchId;

  PlacementRepository get _placements => ref.read(placementRepositoryProvider);

  void _show(int stepId) => setState(() {
    _stepId = stepId;
    _pageId = null;
    _potSwatchId = null;
  });

  DecalRepository get _decals => ref.read(decalRepositoryProvider);

  /// A decal touched: laid, or back to « à poser ». A damaged one opens its
  /// dialog instead.
  Future<void> _toggleDecal(
    PlacedDecal decal,
    String where,
    List<DecalSheet> sheets,
    List<SwatchReview> palette,
  ) async {
    if (decal.linked) return;
    if (decal.state == DecalState.damaged) {
      return _damaged(decal, where, sheets, palette);
    }
    await _decals.setApplied(decal.id, decal.state != DecalState.applied);
  }

  /// « Abîmé… »: replace, paint instead, ignore, or not damaged after all.
  Future<void> _damaged(
    PlacedDecal decal,
    String where,
    List<DecalSheet> sheets,
    List<SwatchReview> palette,
  ) async {
    final choice = await showDamagedDialog(
      context,
      decal: decal,
      where: where,
      sheets: sheets,
      palette: palette,
    );
    switch (choice) {
      case null:
        return;
      case NotDamaged():
        await _decals.setApplied(decal.id, false);
      case Damaged(
        :final outcome,
        :final sheetId,
        :final number,
        :final swatchIds,
      ):
        await _decals.setDamaged(
          decal.id,
          outcome: outcome,
          replacementSheetId: sheetId,
          replacementNumber: number,
          swatchIds: swatchIds,
        );
    }
  }

  /// Decals of the step not laid yet, nor dealt with when damaged: says so
  /// before finishing it. Returns whether to go on.
  Future<bool> _decalsLeftOk(List<PlacedDecal> decals) async {
    final left = [
      for (final d in decals)
        if (!d.linked && !d.done) d,
    ];
    if (left.isEmpty) return true;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          left.length == 1
              ? 'Un décalque à poser'
              : '${left.length} décalques à poser',
        ),
        content: SizedBox(
          width: 420,
          child: Text(
            'Décalques ${frenchList([for (final d in left) d.number])} : '
            'pas encore posés (ou abîmés sans suite). Terminer quand même ?',
          ),
        ),
        actions: [
          UnderlineButton(
            label: 'Annuler',
            onPressed: () => Navigator.pop(context, false),
          ),
          SwatchButton(
            label: 'Terminer quand même',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    return go ?? false;
  }

  /// « Marquage terminé »: the final marking is done; back to the planning.
  Future<void> _finishMarking(
    StepWithZones step,
    List<PlacedDecal> decals,
  ) async {
    if (!await _decalsLeftOk(decals) || !mounted) return;
    final repository = ref.read(stepRepositoryProvider);
    await repository.setDone(step.step.id, true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showNotice(
      '${markingName(step.step.scheme)} terminé',
      onUndo: () => repository.setDone(step.step.id, false),
    );
  }

  void _toggle(PlacedSwatch placed) {
    _placements.setPainted([placed.id], !placed.isPainted);
    setState(() => _potSwatchId = placed.swatchId);
  }

  /// "Étape terminée": the next step not finished in Eric's order (lot 8),
  /// with the arrival question. No question about the colours of the step
  /// just finished (spec); steps it is assembled on, not finished, are
  /// offered too ([finishStep]).
  Future<void> _finish(KitProgress progress, List<PlacedDecal> decals) async {
    if (!await _decalsLeftOk(decals) || !mounted) return;
    final done = await finishStep(context, ref, progress, _stepId, undo: false);
    if (done == null || !mounted) return;
    final next = progress.nextAfter(_stepId, alsoDone: done);
    if (next == null) {
      ScaffoldMessenger.of(context)
          .showNotice('Toutes les étapes sont terminées.');
      _back();
      return;
    }
    _show(next.step.id);
    await arriveAtStep(
      context,
      ref,
      widget.kitId,
      next.step.id,
      alsoDone: done,
    );
  }

  /// Back to the workbench, with the step shown (lot 10).
  void _back() => Navigator.pop(context, _stepId);

  @override
  Widget build(BuildContext context) {
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final progress = ref.watch(kitProgressProvider(widget.kitId));
    final reviews = ref.watch(swatchReviewsProvider(widget.kitId));
    final pages =
        ref.watch(manualPagesProvider(widget.kitId)).value ??
        const <ManualPage>[];
    final store = ref.watch(photoStoreProvider).value;
    final links = ref.watch(stepLinksProvider(widget.kitId)).value ?? const [];
    final scheme = ref.watch(resolvedSchemeProvider(widget.kitId));
    final allDecals =
        ref.watch(placedDecalsProvider(widget.kitId)).value ?? const [];
    final sheets =
        ref.watch(decalSheetsProvider(widget.kitId)).value ??
        const <DecalSheet>[];
    // The final markings of the active scheme come after the last step.
    final steps = <StepWithZones>[
      ...progress.steps,
      for (final m
          in ref.watch(markingStepsProvider(widget.kitId)).value ??
              const <StepWithZones>[])
        if (m.step.scheme == null ||
            scheme?.scheme == null ||
            m.step.scheme == scheme?.scheme)
          m,
    ];
    final index = steps.indexWhere((s) => s.step.id == _stepId);
    if (kit == null || index < 0) return const Scaffold();

    final step = steps[index];
    final decals = decalsOfStep(allDecals, step.step.id, scheme?.scheme);
    final palette = scheme?.reviews ?? const <SwatchReview>[];
    final where = step.step.kind == StepKind.marking
        ? markingName(step.step.scheme).toLowerCase()
        : 'étape ${step.step.number}';
    void toggleDecal(PlacedDecal d) => _toggleDecal(d, where, sheets, palette);
    void damaged(PlacedDecal d) => _damaged(d, where, sheets, palette);
    String? linkedNote(PlacedDecal d) {
      final target = allDecals.where((x) => x.id == d.linkedTo).firstOrNull;
      if (target == null) return 'relié';
      final n = progress.numberOf(target.placement.stepId);
      return '${target.done ? 'posé' : 'à poser'} ét. $n';
    }

    final zone =
        step.zones.where((z) => z.pageId == _pageId).firstOrNull ??
        step.zones.firstOrNull;
    final page = pages.where((p) => p.id == zone?.pageId).firstOrNull;
    final pageNumbers = {for (final p in pages) p.id: p.pageNumber};
    final placements = progress.placementsOf(step.step.id);
    final looks = {
      for (final MapEntry(:key, :value) in reviews.entries)
        key: (number: value.swatch.number, color: value.color),
    };

    return PopScope<int>(
      // The system back gesture comes back with the step shown too.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _header(
                kit.name,
                progress,
                steps,
                index,
                step,
                zone,
                pageNumbers,
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: page == null || zone == null || store == null
                              ? const SizedBox()
                              : Stack(
                                  children: [
                                    Positioned.fill(
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: _pageView(
                                          page,
                                          zone,
                                          store,
                                          placements,
                                          looks,
                                          [
                                            for (final d in decals)
                                              if (d.placement.pageId ==
                                                  zone.pageId)
                                                (
                                                  decal: d,
                                                  note: d.linked
                                                      ? linkedNote(d)
                                                      : null,
                                                ),
                                          ],
                                          toggleDecal,
                                        ),
                                      ),
                                    ),
                                    if (_writing)
                                      Positioned(
                                        left: 12,
                                        top: 12,
                                        bottom: 12,
                                        child: Align(
                                          alignment: Alignment.topLeft,
                                          child: _notesBar(page),
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 340,
                      child: _panel(
                        progress,
                        step,
                        reviews,
                        DecalBlock(
                          decals: decals,
                          sheets: sheets,
                          reviews: reviews,
                          onToggle: toggleDecal,
                          onDamaged: damaged,
                          linkedNote: linkedNote,
                        ),
                        decals,
                        stepReminders(
                          step: step.step,
                          links: links,
                          numberOfStep: {
                            for (final s in progress.steps)
                              s.step.id: s.step.number,
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageView(
    ManualPage page,
    StepZone zone,
    PhotoStore store,
    List<PlacedSwatch> placements,
    Map<int, SwatchLook> looks,
    List<DecalLook> decals,
    ValueChanged<PlacedDecal> onTapDecal,
  ) {
    return StepPageView(
      key: ValueKey(zone.id),
      page: page,
      zone: zone,
      store: store,
      showOverlays: _showOverlays,
      placements: placedPartsOf([
        for (final p in placements)
          if (p.pageId == zone.pageId) p,
      ]),
      looks: looks,
      strokes: _showNotes || _writing ? _notes.strokesOf(page) : const [],
      notes: _writing
          ? NotesInput(
              tool: _noteTool,
              color: _noteColor,
              onChanged: (strokes) => setState(() => _notes.set(page, strokes)),
            )
          : null,
      decals: decals,
      onTapDecal: _writing ? null : onTapDecal,
      onTapPage: (_) {},
      onTapPlacement: _toggle,
    );
  }

  Widget _notesBar(ManualPage page) {
    return NotesToolbar(
      tool: _noteTool,
      color: _noteColor,
      onTool: (tool) => setState(() => _noteTool = tool),
      onColor: (color) => setState(() {
        _noteColor = color;
        if (_noteTool == NoteTool.eraser) _noteTool = NoteTool.pen;
      }),
      onUndo: _notes.canUndo(page)
          ? () => setState(() => _notes.undo(page))
          : null,
    );
  }

  Widget _header(
    String kitName,
    KitProgress progress,
    List<StepWithZones> steps,
    int index,
    StepWithZones step,
    StepZone? zone,
    Map<int, int> pageNumbers,
  ) {
    final marking = step.step.kind == StepKind.marking;
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _back,
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Retour au planning',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kitName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: marking
                            ? markingName(step.step.scheme)
                            : 'Étape ${step.step.number}',
                      ),
                      TextSpan(
                        text:
                            '${marking ? '' : ' sur ${progress.steps.length}'}'
                            '${zone == null ? '' : ' · page ${pageNumbers[zone.pageId] ?? '?'}'}',
                        style: const TextStyle(
                          fontFamily: AppFonts.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          if (step.zones.length > 1)
            for (final z in step.zones) ...[
              PillButton(
                label: 'page ${pageNumbers[z.pageId] ?? '?'}',
                selected: z.id == zone?.id,
                onTap: () => setState(() => _pageId = z.pageId),
              ),
              const SizedBox(width: 8),
            ],
          PillButton(
            label: 'Notes',
            selected: _writing,
            onTap: () => setState(() {
              _writing = !_writing;
              // Notes are written where they can be seen.
              if (_writing) _showNotes = true;
            }),
          ),
          const SizedBox(width: 4),
          LabeledSwitch(
            label: 'Pastilles',
            value: _showOverlays,
            onChanged: (v) => setState(() => _showOverlays = v),
          ),
          LabeledSwitch(
            label: 'Mes notes',
            value: _showNotes,
            onChanged: (v) => setState(() => _showNotes = v),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: index > 0 ? () => _show(steps[index - 1].step.id) : null,
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Étape précédente',
          ),
          IconButton(
            onPressed: index < steps.length - 1
                ? () => _show(steps[index + 1].step.id)
                : null,
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Étape suivante',
          ),
        ],
      ),
    );
  }

  /// The step in three moments (ergonomics lot 6): colours to paint
  /// before, parts to assemble (those fitted bare pointed out), colours to
  /// paint after assembly, carried from earlier steps too.
  Widget _panel(
    KitProgress progress,
    StepWithZones step,
    Map<int, SwatchReview> reviews,
    DecalBlock decalBlock,
    List<PlacedDecal> decals,
    List<String> reminders,
  ) {
    final stepId = step.step.id;
    if (step.step.kind == StepKind.marking) {
      return _markingPanel(step, decalBlock, decals);
    }
    final before = progress.beforeOf(stepId);
    final after = progress.afterOf(stepId);
    final marksAfter = progress.marksAfterOf(stepId);
    final parts = progress.partsOf(stepId);
    final bare = [
      for (final p in parts)
        if (progress.fittedBare(p)) p.partLabel,
    ];
    // Colours of the step, once each, for the pot actions.
    final colours =
        {
            for (final p in [...before, ...after])
              p.swatchId: reviews[p.swatchId],
            for (final m in marksAfter) m.swatchId: reviews[m.swatchId],
          }.values.nonNulls.toList()
          ..sort((a, b) => a.swatch.number.compareTo(b.swatch.number));
    final potColour =
        colours.where((r) => r.swatch.id == _potSwatchId).firstOrNull ??
        colours.firstOrNull;

    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Ergonomics lot 7: sub-assemblies taken up, step apart.
                for (final reminder in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StepReminder(reminder),
                  ),
                if (before.isEmpty &&
                    after.isEmpty &&
                    marksAfter.isEmpty &&
                    parts.isEmpty &&
                    decals.isEmpty)
                  const Text(
                    'Aucune couleur posée sur cette étape.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                if (before.isNotEmpty) ...[
                  _SectionTitle('À peindre avant', count: _countOf(before)),
                  for (final placed in before)
                    _ColourRow(
                      placed: placed,
                      review: reviews[placed.swatchId],
                      rank: progress.colourRank(placed),
                      onChanged: () => _toggle(placed),
                    ),
                  const SizedBox(height: 12),
                ],
                if (parts.isNotEmpty) ...[
                  const _SectionTitle('À assembler'),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: frenchList([
                              for (final p in parts) p.partLabel,
                            ]),
                          ),
                          if (bare.isNotEmpty)
                            TextSpan(
                              text:
                                  ' · ${frenchList(bare)} '
                                  '${bare.length > 1 ? 'montées' : 'montée'} '
                                  'à nu',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (after.isNotEmpty || marksAfter.isNotEmpty) ...[
                  _SectionTitle(
                    'À peindre après assemblage',
                    count: after.isEmpty ? null : _countOf(after),
                  ),
                  for (final placed in after)
                    _ColourRow(
                      placed: placed,
                      review: reviews[placed.swatchId],
                      rank: placed.stepId == stepId
                          ? null
                          : 'reportée depuis l’étape '
                                '${progress.numberOf(placed.stepId)}',
                      onChanged: () => _toggle(placed),
                    ),
                  for (final mark in marksAfter)
                    _MarkAfterRow(
                      review: reviews[mark.swatchId],
                      note: mark.stepId == stepId
                          ? 'repère, rien à cocher'
                          : 'repère de l’étape '
                                '${progress.numberOf(mark.stepId)}',
                    ),
                ],
                if (decals.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  decalBlock,
                ],
                if (potColour != null) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  _potSection(colours, potColour),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: step.step.isDone
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: UnderlineButton(
                      onPressed: () => ref
                          .read(stepRepositoryProvider)
                          .setDone(step.step.id, false),
                      icon: Icons.check_circle,
                      label: 'Terminée · rouvrir l’étape',
                    ),
                  )
                : SwatchButton(
                    onPressed: () => _finish(progress, decals),
                    label: 'Étape terminée',
                  ),
          ),
        ],
      ),
    );
  }

  /// The final marking: its decals only, those laid at a step greyed.
  Widget _markingPanel(
    StepWithZones step,
    DecalBlock decalBlock,
    List<PlacedDecal> decals,
  ) {
    final linked = decals.where((d) => d.linked).length;
    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Après tout le montage et toute la peinture.'
                  '${linked == 0 ? '' : ' ${linked == 1 ? 'Un décalque déjà posé' : '$linked décalques déjà posés'} '
                            'à une étape, en grisé.'}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (decals.isEmpty)
                  const Text(
                    'Aucun décalque posé sur cette page : outil « Décal » '
                    'de l’onglet Pastilles.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  decalBlock,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: step.step.isDone
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: UnderlineButton(
                      onPressed: () => ref
                          .read(stepRepositoryProvider)
                          .setDone(step.step.id, false),
                      icon: Icons.check_circle,
                      label: 'Terminé · rouvrir le marquage',
                    ),
                  )
                : SwatchButton(
                    onPressed: () => _finishMarking(step, decals),
                    label: 'Marquage terminé',
                  ),
          ),
        ],
      ),
    );
  }

  Widget _potSection(List<SwatchReview> colours, SwatchReview colour) {
    final paint = colour.paint;
    final owned = isOwned(paint) && colour.status != SwatchStatus.missing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Pots',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (colours.length > 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in colours)
                ChoiceChip(
                  selected: c.swatch.id == colour.swatch.id,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _potSwatchId = c.swatch.id),
                  avatar: SwatchDot(
                    number: c.swatch.number,
                    color: c.color,
                    size: 24,
                  ),
                  label: Text(
                    c.swatch.manualCode,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  selectedColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(NuancierMetrics.radius),
                  ),
                  side: BorderSide(
                    color: c.swatch.id == colour.swatch.id
                        ? AppColors.text
                        : AppColors.border,
                    width: c.swatch.id == colour.swatch.id ? 2 : 1,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Text(
          paint == null
              ? 'Couleur ${colour.swatch.number} : aucune peinture choisie'
              : 'Couleur ${colour.swatch.number} : ${paint.labelWithName}',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        Text(
          paint == null ? 'pas en stock' : ownedText(paint),
          style: TextStyle(
            fontSize: 13,
            color: owned ? AppColors.inStockText : AppColors.missingText,
          ),
        ),
        const SizedBox(height: 12),
        if (owned)
          Row(
            children: [
              UnderlineButton(
                onPressed: () => openPot(context, ref, paint!),
                icon: Icons.water_drop_outlined,
                label: 'Pot ouvert',
              ),
              const SizedBox(width: NuancierMetrics.gapL),
              UnderlineButton(
                onPressed: () => finishPot(context, ref, paint!),
                icon: Icons.check,
                label: 'Pot terminé',
              ),
            ],
          )
        else if (paint != null)
          _shoppingButton(paint),
      ],
    );
  }

  /// A colour not in stock: it is on the shopping list (computed), or
  /// ordered.
  Widget _shoppingButton(CatalogEntry paint) {
    final ordered =
        ref
            .watch(purchaseListProvider)
            ?.lineOfPaint(paint.paint.id)
            ?.isOrdered ??
        false;
    return Row(
      children: [
        Icon(
          ordered
              ? Icons.local_shipping_outlined
              : Icons.shopping_cart_outlined,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 8),
        Text(
          ordered ? 'Commandée' : 'Dans la liste d’achats',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(width: 16),
        UnderlineButton(
          onPressed: () => openShoppingList(context),
          label: 'Voir la liste',
        ),
      ],
    );
  }
}

/// One colour of a part at this step, with its "painted" box.
/// « 2 sur 3 peintes ».
String _countOf(List<PlacedSwatch> colours) {
  final painted = colours.where((p) => p.isPainted).length;
  return '$painted sur ${colours.length} '
      '${colours.length > 1 ? 'peintes' : 'peinte'}';
}

/// Title of a moment of the step, small capitals, with its count.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.count});

  final String title;
  final String? count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          if (count != null)
            Text(
              count!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

/// A colour mark painted after assembly (a sub-assembly): nothing to tick.
class _MarkAfterRow extends StatelessWidget {
  const _MarkAfterRow({required this.review, required this.note});

  final SwatchReview? review;
  final String note;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const SizedBox(width: 48),
          SwatchDot(
            number: review?.swatch.number ?? 0,
            color: review?.color,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: review?.swatch.manualCode ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: '  $note',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColourRow extends StatelessWidget {
  const _ColourRow({
    required this.placed,
    required this.review,
    required this.rank,
    required this.onChanged,
  });

  final PlacedSwatch placed;
  final SwatchReview? review;
  final String? rank;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final painted = placed.isPainted;
    return InkWell(
      onTap: onChanged,
      borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Checkbox(
              value: painted,
              onChanged: (_) => onChanged(),
              // Green says "painted"; the accent is for actions.
              fillColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? AppColors.inStockText
                    : Colors.transparent,
              ),
            ),
            SwatchDot(
              number: review?.swatch.number ?? 0,
              color: review?.color,
              size: 28,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: placed.partLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: ' · ${review?.swatch.manualCode ?? ''}'),
                    if (rank != null)
                      TextSpan(
                        text: '  $rank',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  color: painted ? AppColors.textSecondary : AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
