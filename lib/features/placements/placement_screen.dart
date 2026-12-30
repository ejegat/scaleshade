import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show DecalSheet, ManualPage, Part, Sprue, StepKind, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/labeled_switch.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../kits/kit_repository.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import '../palette/palette_repository.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../variants/retouch_tool.dart';
import '../variants/sharing.dart';
import '../variants/variants_screen.dart';
import '../reading/colour_table_repository.dart';
import '../steps/marking_steps.dart';
import '../steps/step_links.dart';
import '../steps/step_repository.dart';
import 'decal_repository.dart';
import 'placement_repository.dart';
import 'step_page_view.dart';
import 'step_view.dart';
import 'placement_tool.dart';
import 'paint_tool.dart';
import 'part_tool.dart';
import 'step_ref_tool.dart';
import 'decal_tool.dart';
import 'notes_tool.dart';
import 'step_contents.dart';
import '../variants/variant_data.dart' show SwatchLabel, compareSwatches;

/// Screen 4: guided entry of a step (brick 7d). Tool "Peinture": a palette
/// colour, then each of its markers printed in the step. Tool "Pièce": the
/// part's number on the pad, then its printed reference; its colours are
/// chosen right after. Tool "Notes" (lot 4): the stylus writes on the page,
/// with the note tools in a bar laid on it. Tool "Étape" (lot 7): the
/// number of an earlier step on the pad, then its printed reference: the
/// step takes up that sub-assembly. Tool "Décal" (brick 10b): a sheet, the
/// decal's number on the pad, then its printed marker. The marking pages
/// come after the assembly steps; there, a decal already laid at a step is
/// linked to it. "Étape vérifiée" when the step is complete.
///
/// With [variantId] (brick 9), the screen is in variant mode: the parts show
/// the colours of the variant, "Peinture" touches them up, "Décal" leaves
/// decals out or lays those of the variant's own sheet, and nothing of the
/// original is placed, moved or verified. "Notes" writes on the variant's
/// own layer; [guided] goes from one part to share out to the next (9b).
class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({
    super.key,
    required this.kitId,
    this.variantId,
    this.guided = false,
  });

  final int kitId;
  final int? variantId;
  final bool guided;

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends ConsumerState<PlacementScreen>
    implements PlacementHost {
  int _stepIndex = 0;

  /// Page shown for a step over two pages; null for its first page.
  int? _pageId;
  bool _showNotes = true;
  bool _showVariantNotes = true;
  bool _showOverlays = true;

  /// The steps shown at the last build, in order.
  List<StepWithZones> _steps = const [];

  /// The guided pass waits for its first part.
  late bool _toStart = widget.guided;

  late final _paint = PaintTool(this);
  late final _part = PartTool(this);
  late final _stepRef = StepRefTool(this);
  late final _decal = DecalTool(this);
  late final _notes = NotesTool(
    this,
    palette: _retouch?.panel ?? _paint.panel,
    variantId: widget.variantId,
    firstColours: _retouch?.penColours,
  );

  /// Reads the original's notes under a variant's own.
  late final _originalNotes = NotesTool(this, palette: _paint.panel);
  late final _tools = [_paint, _part, _stepRef, _decal, _notes];

  /// « Peinture » in a variant; null when the original is entered.
  late final RetouchTool? _retouch = widget.variantId == null
      ? null
      : RetouchTool(this, _schemeKey, guided: widget.guided);
  late PlacementTool _tool = _retouch ?? _paint;

  SchemeKey get _schemeKey =>
      (kitId: widget.kitId, variantId: widget.variantId);

  @override
  StepView? view;

  @override
  void update(VoidCallback change) => setState(change);

  @override
  void snack(String text, {VoidCallback? onUndo}) =>
      ScaffoldMessenger.of(context).showNotice(text, onUndo: onUndo);

  @override
  void stopMoving() {
    for (final tool in _tools) {
      tool.cancelMove();
    }
  }

  void _goToStep(int index) => setState(() {
    _stepIndex = index;
    _pageId = null;
    stopMoving();
    for (final tool in [..._tools, ?_retouch]) {
      tool.clearTyped();
    }
  });

  @override
  void showStep(int stepId, int pageId) {
    final index = _steps.indexWhere((s) => s.step.id == stepId);
    if (index < 0) return;
    if (_steps.indexWhere((s) => s.step.id == view?.step.step.id) != index) {
      _goToStep(index);
    }
    setState(() => _pageId = pageId);
  }

  /// The tool at work: on a marking page, only "Décal" and "Notes" apply.
  PlacementTool _toolOf(StepView view) =>
      view.marking && _tool != _notes ? _decal : _tool;

  /// The tool with something waiting for its new point, if any.
  PlacementTool? _movingTool(StepView view) =>
      _tools.where((t) => t.movingHint(view) != null).firstOrNull;

  Future<void> _tapPage(Offset point) async {
    final view = this.view;
    if (view == null) return;
    if (_movingTool(view) case final moving?) {
      await moving.moveTo(point);
    } else {
      await _toolOf(view).tapPage(view, point);
    }
  }

  /// « Toute l'étape après montage », or back to before when all are.
  Future<void> _toggleStepAfter(StepView view) async {
    final repository = ref.read(placementRepositoryProvider);
    final after = !view.allAfter;
    final snapshot = await repository.setStepPaintAfter(
      view.step.step.id,
      after,
    );
    if (!mounted) return;
    snack(
      after
          ? 'Étape ${view.step.step.number} : tout se peint après montage'
          : 'Étape ${view.step.step.number} : tout se peint avant montage',
      onUndo: () => repository.restorePaintAfter(snapshot),
    );
  }

  /// "Étape vérifiée": the step is complete; on to the next one.
  Future<void> _verify(List<StepWithZones> steps, int index) async {
    final step = steps[index];
    await ref.read(stepRepositoryProvider).setStepVerified(step.step.id, true);
    if (!mounted) return;
    final name = step.step.kind == StepKind.marking
        ? markingName(step.step.scheme)
        : 'Étape ${step.step.number}';
    if (index < steps.length - 1) {
      _goToStep(index + 1);
      snack('$name vérifié${step.step.kind == StepKind.marking ? '' : 'e'}');
    } else {
      snack(
        '$name vérifié${step.step.kind == StepKind.marking ? '' : 'e'} : '
        'c’était la dernière étape.',
      );
    }
  }

  /// Name of the paint behind each swatch, when known.
  Map<int, String> _paintNames(Iterable<SwatchReview> reviews) => {
    for (final r in reviews) r.swatch.id: ?shownPaintName(r),
  };

  /// Colour of each swatch: the paint used, or the manual's one.
  Map<int, SwatchLook> _looks(Iterable<SwatchReview> reviews) => {
    for (final r in reviews)
      r.swatch.id: (number: r.swatch.label, color: r.color),
  };

  @override
  Widget build(BuildContext context) {
    final kitId = widget.kitId;
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == kitId)
        .firstOrNull;
    final pages =
        ref.watch(manualPagesProvider(kitId)).value ?? const <ManualPage>[];
    final assembly =
        ref.watch(stepsProvider(kitId)).value ?? const <StepWithZones>[];
    final variantId = widget.variantId;
    final resolved = variantId == null
        ? null
        : ref.watch(schemeProvider(_schemeKey));
    // While loading, or once the variant is gone.
    if (variantId != null && resolved?.variant == null) return const Scaffold();
    final colours = resolved?.colours;
    bool shownScheme(String? scheme) =>
        resolved == null ||
        scheme == null ||
        resolved.scheme == null ||
        scheme == resolved.scheme;
    // The final markings come after the assembly steps (brick 10).
    final steps = [
      ...assembly,
      for (final m
          in ref.watch(markingStepsProvider(kitId)).value ??
              const <StepWithZones>[])
        if (shownScheme(m.step.scheme)) m,
    ];
    final decals = [
      for (final d
          in ref.watch(placedDecalsProvider(kitId)).value ??
              const <PlacedDecal>[])
        // In a variant, those it leaves out show too, to lay them again.
        if (colours == null
            ? d.placement.variantId == null && d.sheet.variantId == null
            : colours.isOwnDecal(d) && shownScheme(d.placement.scheme))
          d,
    ];
    final sheets =
        ref.watch(decalSheetsProvider(kitId)).value ?? const <DecalSheet>[];
    final allSwatches = ref.watch(swatchesProvider(kitId)).value ?? const [];
    final originalParts =
        ref.watch(placedPartsProvider(kitId)).value ?? const [];
    final placed = colours?.partsOf(originalParts) ?? originalParts;
    final originalMarks =
        ref.watch(colourMarksProvider(kitId)).value ?? const [];
    final marks =
        colours?.marksOf(originalMarks, originalParts) ?? originalMarks;
    final links = ref.watch(stepLinksProvider(kitId)).value ?? const [];
    final rows = ref.watch(colourTableRowsProvider(kitId)).value ?? const [];
    final declared = ref.watch(partsProvider(kitId)).value ?? const <Part>[];
    final sprues = ref.watch(spruesProvider(kitId)).value ?? const <Sprue>[];
    final store = ref.watch(photoStoreProvider).value;
    final review = ref.watch(reviewerProvider);
    if (kit == null) return const Scaffold();
    _steps = steps;
    final sharing = variantId == null
        ? null
        : ref.watch(sharingProvider(_schemeKey));
    if (_toStart && sharing != null && steps.isNotEmpty) {
      _toStart = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _retouch?.next();
      });
    }

    final schemes = schemesOf(allSwatches, kit.scheme);
    final scheme =
        resolved?.scheme ??
        (schemes.contains(kit.scheme) ? kit.scheme : schemes.firstOrNull);
    // A touch-up takes any colour of the scheme or of the variant.
    final swatches = swatchesOfScheme(colours?.swatches ?? allSwatches, scheme)
      ..sort(compareSwatches);
    final reviews =
        resolved?.all.values ?? [for (final s in allSwatches) review(s)];

    final stepIndex = steps.isEmpty ? 0 : _stepIndex.clamp(0, steps.length - 1);
    final step = steps.isEmpty ? null : steps[stepIndex];
    final zones = step?.zones ?? const <StepZone>[];
    final zone =
        zones.where((z) => z.pageId == _pageId).firstOrNull ??
        zones.firstOrNull;
    final page = pages.where((p) => p.id == zone?.pageId).firstOrNull;
    final pageNumbers = {for (final p in pages) p.id: p.pageNumber};
    final view = step == null || zone == null
        ? null
        : StepView(
            kit: kit,
            step: step,
            zone: zone,
            page: page,
            swatches: swatches,
            looks: _looks(reviews),
            paintNames: _paintNames(reviews),
            parts: [
              for (final p in placed)
                if (p.placement.stepId == step.step.id) p,
            ],
            marks: [
              for (final m in marks)
                if (m.stepId == step.step.id) m,
            ],
            rows: rows,
            sprues: sprues,
            declared: declared,
            stepNumbers: {for (final s in assembly) s.step.id: s.step.number},
            links: [
              for (final l in links)
                if (l.stepId == step.step.id) l,
            ],
            decals: [
              for (final d in decals)
                if (d.placement.stepId == step.step.id) d,
            ],
            allDecals: decals,
            sheets: sheets,
            schemes: markingSchemes(schemes),
            colours: colours,
          );
    this.view = view;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (resolved?.variant case final variant?)
              ScreenHeader(
                title: 'Variante : ${variant.name} · ${kit.name}',
                badge: switch (sharing?.toShare.length ?? 0) {
                  0 => null,
                  final n => '$n à répartir',
                },
              )
            else ...[
              KitHeader(kit: kit, current: PrepStep.placements),
              if (ref.watch(resolvedSchemeProvider(kitId))?.variant
                  case final active?)
                _ActiveVariantNote(kitId: kitId, name: active.name),
            ],
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: view == null
                          ? _empty(
                              'Découpez d’abord les étapes de la notice : '
                              'onglet « 5 Étapes ».',
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _toolbar(steps, stepIndex, view, pageNumbers),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: Card(
                                    clipBehavior: Clip.antiAlias,
                                    child: page == null || store == null
                                        ? const SizedBox()
                                        : Stack(
                                            children: [
                                              Positioned.fill(
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    12,
                                                  ),
                                                  child: _pageView(
                                                    view,
                                                    page,
                                                    store,
                                                  ),
                                                ),
                                              ),
                                              if (_tool == _notes)
                                                Positioned(
                                                  left: 12,
                                                  top: 12,
                                                  bottom: 12,
                                                  child: Align(
                                                    alignment:
                                                        Alignment.topLeft,
                                                    child: _notes.bar(
                                                      view,
                                                      page,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _hint(view),
                              ],
                            ),
                    ),
                  ),
                  SizedBox(width: 340, child: _panel(view, steps, stepIndex)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageView(StepView view, ManualPage page, PhotoStore store) {
    final zone = view.zone;
    final writing = _tool == _notes;
    return StepPageView(
      key: ValueKey(zone.id),
      page: page,
      zone: zone,
      store: store,
      compact: true,
      showOverlays: _showOverlays,
      placements: [
        for (final p in view.parts)
          if (p.placement.pageId == zone.pageId) p,
      ],
      marks: [
        for (final m in view.marks)
          if (m.pageId == zone.pageId) m,
      ],
      links: [
        for (final l in view.links)
          if (l.pageId == zone.pageId)
            (
              link: l,
              label: view.linkLabel(l),
              toCheck: isOutOfOrder(l, view.stepNumbers),
            ),
      ],
      onTapLink: _toolOf(view) == _stepRef ? _stepRef.tapLink : null,
      decals: [
        for (final d in view.decals)
          if (d.placement.pageId == zone.pageId)
            (decal: d, note: view.linkNote(d)),
      ],
      onTapDecal: _toolOf(view) == _decal ? _decal.tapDecal : null,
      highlightedDecalId: _decal.movingId,
      highlightedMarkId: _retouch?.currentMarkId ?? _paint.movingId,
      highlightedLinkId: _stepRef.movingId,
      looks: view.looks,
      strokes: _showOwnNotes || writing ? _notes.strokesOf(page) : const [],
      backStrokes: _retouch != null && _showNotes
          ? _originalNotes.strokesOf(page)
          : const [],
      backFaded: true,
      notes: writing ? _notes.inputOf(page) : null,
      highlightedId: _retouch?.currentPlacementId ?? _part.movingId,
      onTapPage: _tapPage,
      onTapPlacement: (colour) => _editPart(
        view.parts.firstWhere((p) => p.placement.id == colour.placement.id),
      ),
      onTapPart: _editPart,
      onTapLabel: _retouch == null
          ? _part.tapOtherReference
          : (placed, _) => _editPart(placed),
      // With the "Pièce" tool, a touch on a mark places the part.
      onTapMark:
          _retouch?.tapMark ??
          (_toolOf(view) == _paint ? _paint.tapMark : null),
    );
  }

  /// A placed part touched: its colours, in the original or the variant.
  void _editPart(PlacedPart placed) =>
      _retouch == null ? _part.edit(placed) : _retouch.tapPart(placed);

  /// The layer the pen writes on.
  bool get _showOwnNotes => _retouch == null ? _showNotes : _showVariantNotes;

  Widget _empty(String text) {
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }

  Widget _toolbar(
    List<StepWithZones> steps,
    int stepIndex,
    StepView view,
    Map<int, int> pageNumbers,
  ) {
    final zones = view.step.zones;
    return Row(
      children: [
        IconButton(
          onPressed: stepIndex > 0 ? () => _goToStep(stepIndex - 1) : null,
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Étape précédente',
        ),
        Flexible(
          child: Text.rich(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            TextSpan(
              children: [
                TextSpan(
                  text: view.marking
                      ? markingName(view.step.step.scheme)
                      : 'Étape ${view.step.step.number}',
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text:
                      '${view.marking
                          ? view.stepNumbers.isEmpty
                                ? ''
                                : ' après l’étape ${view.stepNumbers.length}'
                          : ' sur ${view.stepNumbers.length}'}'
                      ' · page ${pageNumbers[view.zone.pageId] ?? '?'}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: stepIndex < steps.length - 1
              ? () => _goToStep(stepIndex + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Étape suivante',
        ),
        if (view.marking) ...[
          const SizedBox(width: 4),
          const StatusChip(
            label: 'Page de marquage',
            background: AppColors.surface,
            foreground: AppColors.text,
          ),
        ],
        // The check belongs to the original.
        if (view.verified && widget.variantId == null) ...[
          const SizedBox(width: 4),
          const StatusChip(
            label: '✓ Vérifiée',
            background: AppColors.inStock,
            foreground: AppColors.inStockText,
          ),
        ],
        const SizedBox(width: 12),
        // A step over two pages: one button per page.
        if (zones.length > 1)
          for (final z in zones) ...[
            PillButton(
              label: 'page ${pageNumbers[z.pageId] ?? '?'}',
              selected: z.id == view.zone.id,
              onTap: () => setState(() {
                _pageId = z.pageId;
                stopMoving();
              }),
            ),
            const SizedBox(width: 8),
          ],
        const Spacer(),
        LabeledSwitch(
          label: 'Pastilles',
          value: _showOverlays,
          onChanged: (v) => setState(() => _showOverlays = v),
        ),
        const SizedBox(width: 8),
        LabeledSwitch(
          label: _retouch == null ? 'Mes notes' : 'Notes original',
          value: _showNotes,
          onChanged: (v) => setState(() => _showNotes = v),
        ),
        if (_retouch != null)
          LabeledSwitch(
            label: 'Notes variante',
            value: _showVariantNotes,
            onChanged: (v) => setState(() => _showVariantNotes = v),
          ),
        const SizedBox(width: 8),
        if (_retouch == null)
          IconButton.outlined(
            onPressed: () => openKitTab(context, widget.kitId, PrepStep.sprues),
            icon: const Icon(Icons.view_module_outlined),
            tooltip: 'Pièces de la maquette',
          ),
      ],
    );
  }

  /// What to do next on the page, one line.
  Widget _hint(StepView view) {
    final moving = _movingTool(view)?.movingHint(view);
    final tool = _toolOf(view);
    final (text, icon, background, colour) = moving != null
        ? (moving, Icons.open_with, AppColors.toCheck, AppColors.toCheckText)
        : (
            tool.hint(view),
            tool.hintIcon,
            AppColors.background,
            AppColors.textSecondary,
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Icon(icon, color: colour),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: colour, fontSize: 15)),
          ),
        ],
      ),
    );
  }

  /// In a variant: what is being shared out, the next one of the guided
  /// pass, else the next step.
  Widget _variantAction(
    StepView view,
    List<StepWithZones> steps,
    int stepIndex,
  ) {
    if (_retouch!.action(view) case final action?) {
      return SwatchButton(label: action.label, onPressed: action.onPressed);
    }
    final last = _retouch.guided || stepIndex >= steps.length - 1;
    return SwatchButton(
      label: last ? 'Terminer' : 'Étape suivante',
      onPressed: () => last ? Navigator.pop(context) : _goToStep(stepIndex + 1),
    );
  }

  Widget _panel(StepView? view, List<StepWithZones> steps, int stepIndex) {
    final verifiedCount = steps
        .where((s) => s.zones.isNotEmpty && s.zones.every((z) => z.isVerified))
        .length;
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
                if (view != null)
                  FilterGroup(
                    title: 'Outil',
                    child: FilterTabs<PlacementTool>(
                      options: [
                        for (final tool in [
                          if (!view.marking)
                            ...switch (_retouch) {
                              final retouch? => [retouch],
                              null => [_paint, _part, _stepRef],
                            },
                          _decal,
                          _notes,
                        ])
                          FilterOption(tool, tool.label),
                      ],
                      selected: _toolOf(view),
                      onSelected: (tool) => setState(() {
                        _tool = tool;
                        stopMoving();
                        // Notes are written where they can be seen.
                        if (tool == _notes) {
                          if (_retouch == null) _showNotes = true;
                          _showVariantNotes = true;
                        }
                      }),
                    ),
                  ),
                if (view != null && view.marking && _retouch == null)
                  const Text(
                    'Peinture, Pièce et Étape : sans objet sur une page de '
                    'marquage.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 16),
                if (view != null) ...[
                  _toolOf(view).panel(view),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  if (view.marking)
                    ..._decal.markingList(view)
                  else
                    StepContents(
                      view: view,
                      decalRows: _decal.rows(view),
                      onToggleAfter: () => _toggleStepAfter(view),
                      onOpenStep: (number) => _goToStep(number - 1),
                      onRemoveLink: (link) => _stepRef.removeLink(view, link),
                      onStartsSubassembly: (starts) => ref
                          .read(stepLinkRepositoryProvider)
                          .setStartsSubassembly(view.step.step.id, starts),
                      onTapPart: _editPart,
                      onTapMark: _retouch?.tapMark ?? _paint.tapMark,
                    ),
                ],
              ],
            ),
          ),
          if (view != null && _retouch != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: _variantAction(view, steps, stepIndex),
            ),
          if (view != null && _retouch == null)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderLight)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StepSummary(view: view),
                  const SizedBox(height: 4),
                  Text(
                    'Étapes vérifiées : $verifiedCount sur ${steps.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (view.verified)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () => ref
                          .read(stepRepositoryProvider)
                          .setStepVerified(view.step.step.id, false),
                      icon: const Icon(Icons.undo),
                      label: const Text('Reprendre l’étape'),
                    )
                  else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: () => _verify(steps, stepIndex),
                      icon: const Icon(Icons.check),
                      label: Text(
                        !view.marking
                            ? 'Étape vérifiée'
                            : view.step.zones.length > 1
                            ? 'Pages vérifiées'
                            : 'Page vérifiée',
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The original is entered while a variant is the one being built: said, so
/// that a colour changed here is no surprise.
class _ActiveVariantNote extends StatelessWidget {
  const _ActiveVariantNote({required this.kitId, required this.name});

  final int kitId;
  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
    color: AppColors.toCheck,
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Vous modifiez l’original. Le schéma actif est « $name ».',
            style: const TextStyle(color: AppColors.toCheckText),
          ),
        ),
        UnderlineButton(
          label: 'Schémas',
          onPressed: () => openVariants(context, kitId),
        ),
      ],
    ),
  );
}
