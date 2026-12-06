import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../kits/preparation.dart';
import '../../core/database/app_database.dart'
    show ManualPage, PaletteSwatch, StepZone;
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../kits/kit_repository.dart';
import '../manual/annotations.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import '../palette/palette_repository.dart';
import '../palette/palette_review.dart';
import '../reading/colour_table.dart';
import '../reading/colour_table_repository.dart';
import '../reading/colour_table_screen.dart';
import '../reading/marker_reader.dart';
import '../reading/part_code_reading.dart';
import '../reading/step_reading_dialogs.dart';
import '../steps/step_repository.dart';
import 'part_picker_dialog.dart';
import 'placement_repository.dart';
import 'placement_summary.dart';
import 'plan_parts.dart' show partsProvider;
import 'proposals.dart';
import 'sprues_dialog.dart';
import 'step_page_view.dart';

/// Screen 4: places the palette colours on the parts, step by step.
class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends ConsumerState<PlacementScreen> {
  int _stepIndex = 0;

  /// Page shown for a step over two pages; null for its first page.
  int? _pageId;
  int? _swatchId;
  bool _showNotes = false;

  /// Placement waiting for its new position after "Déplacer".
  PlacedSwatch? _moving;

  /// Sprue of the last part chosen, offered first next time.
  String? _lastSprue;

  PlacementRepository get _repo => ref.read(placementRepositoryProvider);

  void _goToStep(int index) => setState(() {
    _stepIndex = index;
    _pageId = null;
    _moving = null;
  });

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  String _swatchTitle(PaletteSwatch swatch) =>
      'couleur ${swatch.number} (${swatch.manualCode})';

  Future<void> _tapPage(
    Offset point,
    StepWithZones step,
    StepZone zone,
    List<PaletteSwatch> swatches,
    List<PlacedSwatch> stepPlacements,
  ) async {
    if (_moving case final moving?) {
      setState(() => _moving = null);
      await _repo.movePlacement(moving.placement.id, point.dx, point.dy);
      return;
    }
    final swatch = swatches.where((s) => s.id == _swatchId).firstOrNull;
    if (swatch == null) {
      _snack('Choisissez d’abord une couleur dans la palette, à droite.');
      return;
    }
    final sprues = ref.read(spruesProvider(widget.kitId)).value ?? const [];
    final parts = ref.read(partsProvider(widget.kitId)).value ?? const [];
    final picked = await showPartPicker(
      context,
      title: 'Pièce en ${_swatchTitle(swatch)}',
      sprues: sprues,
      parts: parts,
      lastSprue: _lastSprue,
      marked: {
        for (final p in stepPlacements)
          if (p.placement.swatchId == swatch.id)
            if (p.part case final part?) part.reference,
      },
    );
    if (picked == null) return;
    _lastSprue = picked.sprue ?? sprueOf(picked.reference);
    await _repo.addPlacement(
      kitId: widget.kitId,
      stepId: step.step.id,
      pageId: zone.pageId,
      swatchId: swatch.id,
      partReference: picked.reference,
      sprue: picked.sprue,
      x: point.dx,
      y: point.dy,
    );
  }

  Future<void> _tapPlacement(
    PlacedSwatch placed,
    List<PaletteSwatch> swatches,
  ) async {
    if (_moving != null) {
      setState(() => _moving = null);
      return;
    }
    final swatch = swatches
        .where((s) => s.id == placed.placement.swatchId)
        .firstOrNull;
    final proposed = placed.isProposed;
    final noPart = placed.part == null;
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          '${noPart ? 'Sans pièce' : placed.partLabel} · '
          '${swatch == null ? 'couleur' : _swatchTitle(swatch)}',
        ),
        children: [
          if (proposed)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                placed.placement.isUncertain
                    ? 'Proposée par la lecture, incertaine : '
                          '${_doubt(placed)}'
                    : 'Proposée par la lecture, à vérifier.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          for (final (value, icon, label) in [
            if (proposed && !noPart) ('validate', Icons.check, 'Valider'),
            if (noPart) ('part', Icons.tag, 'Choisir la pièce'),
            if (proposed && noPart)
              ('validate', Icons.check, 'Valider sans pièce'),
            if (!noPart) ('part', Icons.tag, 'Changer la pièce'),
            ('swatch', Icons.palette_outlined, 'Changer la couleur'),
            ('move', Icons.open_with, 'Déplacer la pastille'),
            ('delete', Icons.delete_outline, 'Retirer la pastille'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, value),
              child: SizedBox(
                height: kMinTouchTarget,
                child: Row(
                  children: [
                    Icon(icon),
                    const SizedBox(width: 16),
                    Text(label, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'validate':
        await _repo.validatePlacements([placed.placement.id]);
      case 'part':
        final parts = ref.read(partsProvider(widget.kitId)).value ?? const [];
        final picked = await showPartPicker(
          context,
          parts: parts,
          title:
              'Pièce en ${swatch == null ? 'couleur' : _swatchTitle(swatch)}',
          sprues: ref.read(spruesProvider(widget.kitId)).value ?? const [],
          initialReference: placed.part?.reference,
          initialSprue: placed.part?.sprue,
        );
        if (picked != null) {
          await _repo.updatePlacement(
            widget.kitId,
            placed,
            partReference: picked.reference,
            sprue: picked.sprue,
          );
        }
      case 'swatch':
        final id = await _chooseSwatch(swatches, placed.placement.swatchId);
        if (id != null) {
          await _repo.updatePlacement(widget.kitId, placed, swatchId: id);
        }
      case 'move':
        setState(() => _moving = placed);
      case 'delete':
        await _repo.deletePlacement(placed);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                noPart
                    ? 'Pastille sans pièce retirée'
                    : 'Pastille retirée de ${placed.partLabel}',
              ),
              action: SnackBarAction(
                label: 'Annuler',
                onPressed: () => _repo.addPlacement(
                  kitId: widget.kitId,
                  stepId: placed.placement.stepId,
                  pageId: placed.placement.pageId,
                  swatchId: placed.placement.swatchId,
                  partReference: placed.part?.reference,
                  sprue: placed.part?.sprue,
                  x: placed.placement.x,
                  y: placed.placement.y,
                  proposed: placed.isProposed,
                  uncertain: placed.placement.isUncertain,
                ),
              ),
            ),
          );
    }
  }

  /// Why the reading is unsure of a proposal.
  String _doubt(PlacedSwatch placed) {
    final part = placed.part;
    if (part == null) {
      return 'aucune pièce n’est nommée près de la case. Choisissez la '
          'pièce, ou validez sans pièce.';
    }
    if (part.isUnused) {
      return '${part.reference} est grisée sur le plan des pièces.';
    }
    return '${part.reference} est absente du plan des pièces, ou une autre '
        'pièce est aussi proche de la case.';
  }

  Future<int?> _chooseSwatch(List<PaletteSwatch> swatches, int current) {
    final looks = _looks(swatches);
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Nouvelle couleur'),
        children: [
          for (final s in swatches)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, s.id),
              child: SizedBox(
                height: kMinTouchTarget,
                child: Row(
                  children: [
                    SwatchDot(number: s.number, color: looks[s.id]?.color),
                    const SizedBox(width: 16),
                    Text(
                      s.manualCode,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: s.id == current
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Name of the paint behind each swatch, when known.
  Map<int, String> _paintNames(List<PaletteSwatch> swatches) {
    final catalog = ref.read(catalogProvider).value ?? const [];
    final matches = ref.read(matchesProvider).value ?? MatchIndex.empty;
    final byId = {for (final e in catalog) e.paint.id: e};
    return {
      for (final s in swatches)
        if (reviewSwatch(s, byId, matches).paint case final paint?)
          s.id: paint.paint.name,
    };
  }

  /// Colour of each swatch: the paint used, or the manual's one.
  Map<int, SwatchLook> _looks(List<PaletteSwatch> swatches) {
    final catalog = ref.read(catalogProvider).value ?? const [];
    final matches = ref.read(matchesProvider).value ?? MatchIndex.empty;
    final byId = {for (final e in catalog) e.paint.id: e};
    return {
      for (final s in swatches)
        s.id: (number: s.number, color: reviewSwatch(s, byId, matches).color),
    };
  }

  Future<void> _showSpruePlan(ManualPage page, PhotoStore store) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: Image.file(
                  store.fileOf(page.imagePath),
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filledTonal(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
                tooltip: 'Fermer',
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Reads the colour codes next to the parts on every page with a step,
  /// against the validated colour table, and proposes them as placements
  /// to check. Eric's placements are never touched.
  Future<void> _readPartCodes() async {
    final kit = ref
        .read(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    if (kit == null) return;
    final messenger = ScaffoldMessenger.of(context);
    // Read from the database: the `.future` of a provider nobody watches
    // here never completes.
    final rows = await ref
        .read(colourTableRepositoryProvider)
        .watchRows(widget.kitId)
        .first;
    if (!mounted) return;
    final profile = ColourCodeProfile.forKit(kit.manufacturer, [
      for (final r in rows) (code: r.code, label: r.label),
    ]);
    if (profile.style != CodeStyle.boxedNumbers) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'La lecture des codes près des pièces ne connaît pour '
            'l’instant que les notices Platz / NuNu.',
          ),
        ),
      );
      return;
    }
    final service = await ref.read(partCodeReadingServiceProvider.future);
    try {
      await service.rulesOf(widget.kitId, profile);
    } on NoColourTable {
      if (!mounted) return;
      await _askForColourTable();
      return;
    }
    final pages = await service.pagesToRead(widget.kitId);
    if (!mounted) return;
    final result = await runReading(
      context,
      title: 'Lecture des couleurs des pièces',
      pageCount: pages.length,
      fallback: 'Les couleurs se posent toujours à la main.',
      read: (reader, onProgress, isCancelled) => service.read(
        widget.kitId,
        reader: reader,
        profile: profile,
        onProgress: (done, _) => onProgress(done),
        isCancelled: isCancelled,
      ),
    );
    if (result == null || !mounted) return;
    final db = ref.read(databaseProvider);
    final marks = await watchCodeMarks(db, widget.kitId).first;
    final steps = await ref
        .read(stepRepositoryProvider)
        .watchSteps(widget.kitId)
        .first;
    final allSwatches = await ref
        .read(paletteRepositoryProvider)
        .watchSwatches(widget.kitId)
        .first;
    final parts = await (db.select(
      db.parts,
    )..where((p) => p.kitId.equals(widget.kitId))).get();
    final proposals = proposalsFrom(
      marks: marks,
      steps: steps,
      // The scheme shown first, then the others.
      swatches: [...swatchesOfScheme(allSwatches, kit.scheme), ...allSwatches],
      parts: parts,
    );
    final kept = await _repo.replaceProposals(widget.kitId, proposals);
    final unsure = proposals.where((p) => p.uncertain).length;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          kept == 0
              ? 'Aucune couleur à proposer'
              : '${plural(kept, 'couleur')} proposée${kept > 1 ? 's' : ''} '
                    'sur ${plural(result.pages, 'page')}',
        ),
        content: SizedBox(
          width: 520,
          child: Text(
            result.marks.isEmpty
                ? 'La lecture ne garde que les codes du tableau des '
                      'couleurs validé. Posez les couleurs à la main.'
                : kept == 0
                ? 'Les codes lus sont déjà posés. Rien n’a changé.'
                : 'Elles sont posées « à vérifier », en bleu sur chaque '
                      'étape ; ${unsure == 0 ? 'aucune n’est incertaine' : '${plural(unsure, 'incertaine')}, entourée${unsure > 1 ? 's' : ''} d’orange'}. '
                      'Touchez-en une pour la valider ou la corriger, ou '
                      '« Tout valider » pour les sûres d’une étape. Vos '
                      'pastilles n’ont pas été modifiées.',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  /// The reading next to the parts needs the validated colour table.
  Future<void> _askForColourTable() async {
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Validez d’abord le tableau des couleurs'),
        content: const SizedBox(
          width: 480,
          child: Text(
            'La lecture ne cherche près des pièces que les codes du tableau '
            'des couleurs, une fois validé : c’est sa liste de référence.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ouvrir le tableau des couleurs'),
          ),
        ],
      ),
    );
    if (open != true || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ColourTableScreen(kitId: widget.kitId),
      ),
    );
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
    final allSwatches =
        ref.watch(swatchesProvider(widget.kitId)).value ?? const [];
    final placements =
        ref.watch(placementsWithProposalsProvider(widget.kitId)).value ??
        const [];
    final store = ref.watch(photoStoreProvider).value;
    // Kept up to date for the part picker.
    ref.watch(partsProvider(widget.kitId));
    // Rebuild when the paints behind the swatch colours change.
    ref.watch(catalogProvider);
    ref.watch(matchesProvider);
    if (kit == null) return const Scaffold();

    final schemes = schemesOf(allSwatches, kit.scheme);
    final scheme = schemes.contains(kit.scheme)
        ? kit.scheme
        : schemes.firstOrNull;
    final swatches = swatchesOfScheme(allSwatches, scheme);
    final looks = _looks(allSwatches);
    final swatchById = {for (final s in allSwatches) s.id: s};

    final stepIndex = steps.isEmpty ? 0 : _stepIndex.clamp(0, steps.length - 1);
    final step = steps.isEmpty ? null : steps[stepIndex];
    final zones = step?.zones ?? const <StepZone>[];
    final zone =
        zones.where((z) => z.pageId == _pageId).firstOrNull ??
        zones.firstOrNull;
    final page = pages.where((p) => p.id == zone?.pageId).firstOrNull;
    final pageNumbers = {for (final p in pages) p.id: p.pageNumber};
    final stepPlacements = [
      for (final p in placements)
        if (p.placement.stepId == step?.step.id) p,
    ];
    final spruePlan = pages
        .where((p) => p.id == kit.spruePlanPageId)
        .firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: PrepStep.placements),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: step == null || zone == null
                          ? _empty(
                              'Découpez d’abord les étapes de la notice : '
                              'onglet « 5 Étapes ».',
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _toolbar(
                                  steps,
                                  stepIndex,
                                  zones,
                                  zone,
                                  pageNumbers,
                                  spruePlan,
                                  store,
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: Card(
                                    clipBehavior: Clip.antiAlias,
                                    child: page == null || store == null
                                        ? const SizedBox()
                                        : Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: StepPageView(
                                              key: ValueKey(zone.id),
                                              page: page,
                                              zone: zone,
                                              store: store,
                                              placements: [
                                                for (final p in stepPlacements)
                                                  if (p.placement.pageId ==
                                                      zone.pageId)
                                                    p,
                                              ],
                                              looks: looks,
                                              strokes: _showNotes
                                                  ? decodeStrokes(
                                                      page.annotations,
                                                    )
                                                  : const [],
                                              highlightedId:
                                                  _moving?.placement.id,
                                              onTapPage: (point) => _tapPage(
                                                point,
                                                step,
                                                zone,
                                                swatches,
                                                stepPlacements,
                                              ),
                                              onTapPlacement: (p) =>
                                                  _tapPlacement(p, swatches),
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _banner(stepPlacements, swatchById),
                              ],
                            ),
                    ),
                  ),
                  SizedBox(
                    width: 300,
                    child: _palettePanel(
                      swatches,
                      looks,
                      stepPlacements.where((p) => !p.isProposed).length,
                      placements.where((p) => !p.isProposed).length,
                      placements.where((p) => p.isProposed).length,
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
    List<StepZone> zones,
    StepZone zone,
    Map<int, int> pageNumbers,
    ManualPage? spruePlan,
    PhotoStore? store,
  ) {
    return Row(
      children: [
        IconButton(
          onPressed: stepIndex > 0 ? () => _goToStep(stepIndex - 1) : null,
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Étape précédente',
        ),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Étape ${steps[stepIndex].step.number}',
                style: const TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(
                text:
                    ' sur ${steps.length} · page '
                    '${pageNumbers[zone.pageId] ?? '?'}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: stepIndex < steps.length - 1
              ? () => _goToStep(stepIndex + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Étape suivante',
        ),
        const SizedBox(width: 8),
        // A step over two pages: one button per page.
        if (zones.length > 1)
          for (final z in zones) ...[
            PillButton(
              label: 'page ${pageNumbers[z.pageId] ?? '?'}',
              selected: z.id == zone.id,
              onTap: () => setState(() => _pageId = z.pageId),
            ),
            const SizedBox(width: 8),
          ],
        const Spacer(),
        PillButton(
          label: 'Mes notes',
          selected: _showNotes,
          onTap: () => setState(() => _showNotes = !_showNotes),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
          ),
          onPressed: () => showSpruesDialog(context, kitId: widget.kitId),
          icon: const Icon(Icons.view_module_outlined),
          label: const Text('Grappes'),
        ),
        if (spruePlan != null && store != null) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
            ),
            onPressed: () => _showSpruePlan(spruePlan, store),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Plan des grappes'),
          ),
        ],
      ],
    );
  }

  Widget _banner(
    List<PlacedSwatch> stepPlacements,
    Map<int, PaletteSwatch> swatches,
  ) {
    if (_moving != null) {
      return _bannerBox(
        _moving!.part == null
            ? 'Touchez le nouvel emplacement de la pastille.'
            : 'Touchez le nouvel emplacement de la pastille '
                  '${_moving!.partLabel}.',
        AppColors.toCheck,
        AppColors.toCheckText,
        Icons.open_with,
      );
    }
    final proposed = [
      for (final p in stepPlacements)
        if (p.isProposed) p,
    ];
    if (proposed.isNotEmpty) {
      final sure = [
        for (final p in proposed)
          if (!p.placement.isUncertain && p.part != null) p.placement.id,
      ];
      final unsure = proposed.length - sure.length;
      return _bannerBox(
        '${plural(proposed.length, 'couleur')} proposée'
        '${proposed.length > 1 ? 's' : ''} par la lecture, à vérifier'
        '${unsure == 0 ? '' : ' (${plural(unsure, 'incertaine')}, entourée${unsure > 1 ? 's' : ''} d’orange)'}. '
        'Touchez-en une pour la valider ou la corriger.',
        AppColors.closeMatch,
        AppColors.closeMatchText,
        Icons.document_scanner_outlined,
        action: sure.isEmpty
            ? null
            : FilledButton.icon(
                onPressed: () => _repo.validatePlacements(sure),
                icon: const Icon(Icons.done_all),
                label: Text(
                  sure.length == proposed.length
                      ? 'Tout valider'
                      : 'Valider les ${sure.length} sûres',
                ),
              ),
      );
    }
    final mine = [
      for (final p in stepPlacements)
        if (!p.isProposed) p,
    ];
    final text = toPaintBefore(mine, swatches);
    if (text == null) {
      return _bannerBox(
        mine.isEmpty
            ? 'Aucune couleur posée sur cette étape.'
            : '${plural(mine.length, 'pastille')} sur cette '
                  'étape, déjà peintes.',
        AppColors.background,
        AppColors.textSecondary,
        Icons.info_outline,
      );
    }
    return _bannerBox(
      'À peindre avant cette étape : $text.',
      AppColors.partial,
      AppColors.partialText,
      Icons.format_paint_outlined,
    );
  }

  Widget _bannerBox(
    String text,
    Color background,
    Color color,
    IconData icon, {
    Widget? action,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 15)),
          ),
          if (action != null) ...[const SizedBox(width: 12), action],
        ],
      ),
    );
  }

  Widget _palettePanel(
    List<PaletteSwatch> swatches,
    Map<int, SwatchLook> looks,
    int onStep,
    int total,
    int proposed,
  ) {
    final names = _paintNames(swatches);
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
                  'Palette',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                if (swatches.isEmpty)
                  const Text(
                    'Ajoutez d’abord les couleurs de la notice dans l’onglet '
                    '« 3 Couleurs ».',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in swatches)
                      _SwatchButton(
                        swatch: s,
                        look: looks[s.id],
                        paintName: names[s.id],
                        selected: s.id == _swatchId,
                        onTap: () => setState(
                          () => _swatchId = s.id == _swatchId ? null : s.id,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Choisissez une couleur, puis touchez la pièce sur la page. '
                  'Touchez une pastille posée pour la changer, la déplacer '
                  'ou la retirer. Deux doigts : zoomer.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  '${plural(onStep, 'pastille')} sur cette étape · '
                  '$total sur la notice',
                  style: const TextStyle(fontSize: 14),
                ),
                if (proposed > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${plural(proposed, 'proposition')} de la lecture à '
                    'vérifier',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.closeMatchText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (MlKitTextReader.isAvailable) ...[
                  OutlinedButton.icon(
                    onPressed: _readPartCodes,
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: const Text('Lire les couleurs des pièces'),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A palette colour to place: numbered dot, manual code and paint name.
class _SwatchButton extends StatelessWidget {
  const _SwatchButton({
    required this.swatch,
    required this.look,
    required this.paintName,
    required this.selected,
    required this.onTap,
  });

  final PaletteSwatch swatch;
  final SwatchLook? look;
  final String? paintName;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Couleur ${swatch.number}, ${swatch.manualCode}',
      child: Material(
        color: selected ? AppColors.surface : AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: selected
              ? const BorderSide(color: AppColors.accent, width: 2)
              : const BorderSide(color: Colors.transparent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 126,
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                SwatchDot(number: swatch.number, color: look?.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        swatch.manualCode,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (paintName != null)
                        Text(
                          paintName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check, size: 18, color: AppColors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
