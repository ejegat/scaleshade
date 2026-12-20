import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show
        ColourMark,
        ColourTableRow,
        DecalSheet,
        Kit,
        ManualPage,
        PaletteSwatch,
        Part,
        PartNumbering,
        PlacementLabel,
        Sprue,
        StepKind,
        StepLink,
        StepZone;
import '../../core/database/parts_upkeep.dart' show partLabel;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/labeled_switch.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../catalog/catalog_repository.dart';
import '../catalog/match_repository.dart';
import '../kits/kit_repository.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import '../manual/notes.dart';
import '../palette/palette_repository.dart';
import '../palette/palette_review.dart';
import '../parts/parts_repository.dart' show partsRepositoryProvider;
import '../reading/colour_table_repository.dart';
import '../steps/marking_steps.dart';
import '../steps/step_links.dart';
import '../steps/step_repository.dart';
import 'colour_selector_dialog.dart';
import 'decal_keypad.dart';
import 'decal_repository.dart';
import 'guided_entry.dart';
import 'paint_timing.dart';
import 'part_keypad.dart';
import 'part_picker_dialog.dart';
import 'placement_repository.dart';
import 'step_page_view.dart';
import '../../core/utils/paint_name.dart';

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
class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

enum _Tool { swatch, part, step, decal, notes }

/// The part typed on the pad: its name, the declared part when there is
/// one, and the sprue chosen.
typedef _TypedPart = ({String reference, Part? part, Sprue? sprue});

/// What the screen shows of the current step, for the tap handlers.
class _StepView {
  const _StepView({
    required this.kit,
    required this.step,
    required this.zone,
    required this.page,
    required this.swatches,
    required this.looks,
    required this.paintNames,
    required this.parts,
    required this.marks,
    required this.rows,
    required this.sprues,
    required this.declared,
    required this.stepNumbers,
    required this.links,
    required this.decals,
    required this.allDecals,
    required this.sheets,
    required this.schemes,
  });

  final Kit kit;
  final StepWithZones step;
  final StepZone zone;
  final ManualPage? page;

  /// Swatches of the scheme shown, by number.
  final List<PaletteSwatch> swatches;
  final Map<int, SwatchLook> looks;
  final Map<int, String> paintNames;

  /// Parts placed and colours marked at this step, every page.
  final List<PlacedPart> parts;
  final List<ColourMark> marks;
  final List<ColourTableRow> rows;
  final List<Sprue> sprues;
  final List<Part> declared;

  /// Number of every step of the kit, by id.
  final Map<int, int> stepNumbers;

  /// Step references of this step, every page (lot 7).
  final List<StepLink> links;

  /// Decals laid at this step, every page, and in the whole kit (brick 10).
  final List<PlacedDecal> decals;
  final List<PlacedDecal> allDecals;
  final List<DecalSheet> sheets;

  /// Schemes a decal can be laid for (« Tous » aside).
  final List<String> schemes;

  /// A final marking (brick 10): decals only.
  bool get marking => step.step.kind == StepKind.marking;

  /// Number of the assembly step where a placement was laid, or null.
  int? stepNumberOfPlacement(int? placementId) {
    final placed = allDecals.where((d) => d.id == placementId).firstOrNull;
    return placed == null ? null : stepNumbers[placed.placement.stepId];
  }

  /// « posé ét. 5 » for a marker linked to a step placement.
  String? linkNote(PlacedDecal decal) {
    if (!decal.linked) return null;
    final n = stepNumberOfPlacement(decal.linkedTo);
    return n == null ? 'relié' : 'posé ét. $n';
  }

  /// « ↩ 8 » of a reference, « ↩ ? » when its step is gone.
  String linkLabel(StepLink link) => '↩ ${stepNumbers[link.fromStepId] ?? '?'}';

  /// The steps a colour of this step can be painted after: this one, then
  /// the later ones (ergonomics lot 6).
  List<PaintStep> get paintSteps => [
    for (final MapEntry(:key, :value) in stepNumbers.entries)
      if (value >= step.step.number) (id: key, number: value),
  ]..sort((a, b) => a.number.compareTo(b.number));

  /// « après montage », « après ét. 6 », or null (painted before).
  String? afterNote(int? paintAfterStepId) => paintAfterNote(
    ownStepId: step.step.id,
    paintAfterStepId: paintAfterStepId,
    numberOf: (id) => stepNumbers[id],
  );

  /// Stored "paint after" step as the selector shows it: a step gone or
  /// earlier reads as this one.
  int? afterStep(int? paintAfterStepId) => effectivePaintAfter(
    ownStepId: step.step.id,
    paintAfterStepId: paintAfterStepId,
    numberOf: (id) => stepNumbers[id],
  );

  /// Whether every colour and mark of the step is painted after assembly
  /// (false when the step has none).
  bool get allAfter {
    final values = [
      for (final p in parts)
        for (final c in p.colours) c.paintAfterStepId,
      for (final m in marks) m.paintAfterStepId,
    ];
    return values.isNotEmpty && values.every((v) => v != null);
  }

  bool get hasColours =>
      marks.isNotEmpty || parts.any((p) => p.colours.isNotEmpty);

  /// Width / height of the page shown (A4 portrait when unknown).
  double get pageRatio {
    final w = page?.imageWidth ?? 0;
    final h = page?.imageHeight ?? 0;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  bool get verified =>
      step.zones.isNotEmpty && step.zones.every((z) => z.isVerified);
}

class _PlacementScreenState extends ConsumerState<PlacementScreen> {
  int _stepIndex = 0;

  /// Page shown for a step over two pages; null for its first page.
  int? _pageId;
  _Tool _tool = _Tool.swatch;

  /// Colour of the "Peinture" tool; stays chosen from step to step.
  int? _swatchId;

  /// Sprue and number of the "Pièce" tool.
  String? _sprue;
  String _digits = '';
  bool _showNotes = true;
  bool _showOverlays = true;

  /// Pen of the "Notes" tool and the notes being written.
  NoteTool _noteTool = NoteTool.pen;
  Color _noteColor = notePenColors.first;
  late final _notes = NotesEditor(ref.read(manualRepositoryProvider));

  /// Placed part waiting for its new point after "Déplacer".
  PlacedPart? _moving;

  /// Colour mark or step reference waiting for its new point (lot 7).
  ColourMark? _movingMark;
  StepLink? _movingLink;

  /// Number of the step taken up, typed with the "Étape" tool.
  String _stepDigits = '';

  /// Sheet, scheme (null: all) and number of the "Décal" tool; the sheet and
  /// scheme stay chosen from step to step.
  int? _sheetId;
  String? _decalScheme;
  String _decalDigits = '';

  /// Decal placement waiting for its new point after "Déplacer".
  PlacedDecal? _movingDecal;

  _StepView? _view;

  PlacementRepository get _repo => ref.read(placementRepositoryProvider);

  void _goToStep(int index) => setState(() {
    _stepIndex = index;
    _pageId = null;
    _moving = null;
    _movingMark = null;
    _movingLink = null;
    _digits = '';
    _stepDigits = '';
    _decalDigits = '';
    _movingDecal = null;
  });

  /// Nothing waits for a new point any more.
  void _stopMoving() {
    _moving = null;
    _movingMark = null;
    _movingLink = null;
    _movingDecal = null;
  }

  DecalRepository get _decals => ref.read(decalRepositoryProvider);

  /// The tool at work: on a marking page, only "Décal" and "Notes" apply.
  _Tool _toolOf(_StepView view) =>
      view.marking && _tool != _Tool.notes ? _Tool.decal : _tool;

  /// The sheet of the "Décal" tool: the one chosen, else the first.
  DecalSheet? _sheetOf(_StepView view) =>
      view.sheets.where((s) => s.id == _sheetId).firstOrNull ??
      view.sheets.firstOrNull;

  /// The scheme a decal is laid for: the marking page's, else the one
  /// chosen when the kit still has it.
  String? _decalSchemeOf(_StepView view) => view.marking
      ? view.step.step.scheme
      : view.schemes.contains(_decalScheme)
      ? _decalScheme
      : null;

  StepLinkRepository get _links => ref.read(stepLinkRepositoryProvider);

  void _snack(String text, {VoidCallback? onUndo}) =>
      ScaffoldMessenger.of(context).showNotice(text, onUndo: onUndo);

  String _swatchTitle(PaletteSwatch swatch) =>
      'couleur ${swatch.number} (${swatch.manualCode})';

  /// The sprue the pad works on: the one chosen, else the first declared.
  Sprue? _sprueOf(_StepView view) {
    if (view.kit.partNumbering != PartNumbering.bySprue) return null;
    return view.sprues.where((s) => s.name == _sprue).firstOrNull ??
        view.sprues.firstOrNull;
  }

  /// The part typed on the pad; null while no number is typed.
  _TypedPart? _typed(_StepView view) {
    final number = int.tryParse(_digits);
    if (number == null) return null;
    final sprue = _sprueOf(view);
    if (sprue != null) {
      final part = view.declared
          .where((p) => p.sprueId == sprue.id && p.number == number)
          .firstOrNull;
      return (
        reference:
            part?.reference ??
            partLabel(
              sprueName: sprue.name,
              number: number,
              numbering: view.kit.partNumbering,
            ),
        part: part,
        sprue: sprue,
      );
    }
    final same = [
      for (final p in view.declared)
        if (p.number == number) p,
    ];
    final part =
        same.where((p) => p.reference == '$number').firstOrNull ??
        (same.length == 1 ? same.single : null);
    return (reference: part?.reference ?? '$number', part: part, sprue: null);
  }

  Future<void> _tapPage(Offset point) async {
    final view = _view;
    if (view == null) return;
    if (_moving case final moving?) {
      setState(() => _moving = null);
      await _repo.movePlacement(moving.placement.id, point.dx, point.dy);
      await _boxLabel(moving.placement.id, moving.partLabel);
      return;
    }
    final at = (x: point.dx, y: point.dy);
    if (_movingMark case final mark?) {
      setState(() => _movingMark = null);
      await _repo.updateColourMark(
        mark.id,
        box: boxAround(at, (width: mark.width, height: mark.height)),
      );
      return;
    }
    if (_movingLink case final link?) {
      setState(() => _movingLink = null);
      await _links.updateBox(
        link.id,
        boxAround(at, (width: link.width, height: link.height)),
      );
      return;
    }
    if (_movingDecal case final decal?) {
      setState(() => _movingDecal = null);
      await _decals.updateBox(
        decal.id,
        boxAround(at, (width: decal.box.width, height: decal.box.height)),
      );
      final store = await ref.read(photoStoreProvider.future);
      await _decals.boxMarker(decal.id, point.dx, point.dy, store);
      return;
    }
    switch (_toolOf(view)) {
      case _Tool.swatch:
        await _addMark(view, point);
      case _Tool.part:
        await _placeTyped(view, point);
      case _Tool.step:
        await _addLink(view, point);
      case _Tool.decal:
        await _placeDecal(view, point);
      case _Tool.notes:
        return;
    }
  }

  /// Lays the decal typed on the pad at the point touched; its printed
  /// number is boxed around the touch. On a marking page, a decal already
  /// laid at a step is linked to it, unless Eric lays another copy.
  Future<void> _placeDecal(_StepView view, Offset point) async {
    final number = normalizeDecalNumber(_decalDigits);
    if (number.isEmpty) {
      _snack('Tapez d’abord le numéro du décalque, à droite.');
      return;
    }
    final sheetId = _sheetOf(view)?.id ?? await _decals.boxSheetOf(view.kit.id);
    int? linkTo;
    if (view.marking) {
      final candidates = linkCandidates(
        decals: view.allDecals,
        assemblyStepIds: view.stepNumbers.keys.toSet(),
        sheetId: sheetId,
        number: number,
        markingScheme: view.step.step.scheme,
      );
      if (candidates.firstOrNull case final first?) {
        final link = await _askLink(
          number,
          view.stepNumbers[first.placement.stepId],
        );
        if (link == null || !mounted) return;
        if (link) linkTo = first.id;
      }
    }
    final id = await _decals.placeDecal(
      kitId: view.kit.id,
      stepId: view.step.step.id,
      pageId: view.zone.pageId,
      sheetId: sheetId,
      number: number,
      scheme: _decalSchemeOf(view),
      linkedPlacementId: linkTo,
      box: boxAround(
        (x: point.dx, y: point.dy),
        (width: decalBoxWidth, height: decalBoxWidth * view.pageRatio),
      ),
    );
    if (mounted) setState(() => _decalDigits = '');
    final store = await ref.read(photoStoreProvider.future);
    await _decals.boxMarker(id, point.dx, point.dy, store);
  }

  /// A decal of a marking page already laid at step [stepNumber]: true to
  /// link it (counted once), false for another copy, null to cancel.
  Future<bool?> _askLink(String number, int? stepNumber) {
    final at = stepNumber == null ? 'une étape' : 'l’étape $stepNumber';
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            DecalDiamond(number: number, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text('Déjà posé à $at')),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Le relier évite de le compter deux fois : il reste dans la '
                'séance de $at.',
              ),
              const SizedBox(height: 16),
              SwatchButton(
                label: 'Relier à $at',
                onPressed: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 20,
                children: [
                  UnderlineButton(
                    label: 'Nouvelle pose (autre exemplaire)',
                    onPressed: () => Navigator.pop(context, false),
                  ),
                  UnderlineButton(
                    label: 'Annuler',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A decal touched: move it, resize its box, change its scheme, count it
  /// apart (linked marker), or remove it.
  Future<void> _tapDecal(PlacedDecal decal) async {
    final view = _view;
    if (view == null) return;
    final scheme = _decalSchemeOf(view);
    final schemeChange = !view.marking && decal.placement.scheme != scheme;
    final note = view.linkNote(decal);
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          'Décalque ${decal.number} · ${sheetLabel(decal.sheet, view.sheets)}'
          '${note == null ? '' : ' · $note'}',
        ),
        children: [
          for (final (value, icon, label) in [
            ('move', Icons.open_with, 'Déplacer le repère'),
            ('bigger', Icons.zoom_out_map, 'Agrandir le cadre'),
            ('smaller', Icons.zoom_in_map, 'Réduire le cadre'),
            if (schemeChange)
              (
                'scheme',
                Icons.swap_horiz,
                scheme == null
                    ? 'Passer à « tous schémas »'
                    : 'Passer au schéma $scheme',
              ),
            if (decal.linked)
              ('unlink', Icons.link_off, 'Compter à part (autre exemplaire)'),
            ('delete', Icons.delete_outline, 'Retirer le décalque'),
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
      case 'move':
        setState(() {
          _stopMoving();
          _movingDecal = decal;
        });
      case 'bigger':
        await _decals.updateBox(decal.id, scaledBox(decal.box, 1.25));
      case 'smaller':
        await _decals.updateBox(decal.id, scaledBox(decal.box, 0.8));
      case 'scheme':
        await _decals.setScheme(decal.id, scheme);
      case 'unlink':
        await _decals.unlink(decal.id);
      case 'delete':
        await _removeDecal(decal);
    }
  }

  Future<void> _removeDecal(PlacedDecal decal) async {
    final removed = await _decals.deletePlacement(decal.id);
    if (!mounted || removed.isEmpty) return;
    final linked = removed.length - 1;
    _snack(
      linked == 0
          ? 'Décalque ${decal.number} retiré'
          : 'Décalque ${decal.number} retiré, avec '
                '${linked == 1 ? '1 repère relié' : '$linked repères reliés'} '
                'au marquage final',
      onUndo: () => _decals.restore(removed),
    );
  }

  /// The step typed on the pad of the "Étape" tool is taken up here: its
  /// printed reference is boxed, centred on the touch.
  Future<void> _addLink(_StepView view, Offset point) async {
    final current = view.step.step.number;
    final typed = int.tryParse(_stepDigits);
    final refusal = stepLinkRefusal(
      typed: typed,
      current: current,
      stepCount: view.stepNumbers.length,
    );
    if (refusal != null) {
      _snack(refusal);
      return;
    }
    final fromStepId = view.stepNumbers.entries
        .firstWhere((e) => e.value == typed)
        .key;
    await _links.addLink(
      stepId: view.step.step.id,
      fromStepId: fromStepId,
      pageId: view.zone.pageId,
      box: boxAround(
        (x: point.dx, y: point.dy),
        (width: stepLinkWidth, height: stepLinkWidth * view.pageRatio),
      ),
    );
  }

  /// A step reference touched: move it, resize its box, or remove it.
  Future<void> _tapLink(StepLink link) async {
    final view = _view;
    if (view == null) return;
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Renvoi ${view.linkLabel(link)}'),
        children: [
          for (final (value, icon, label) in const [
            ('move', Icons.open_with, 'Déplacer le renvoi'),
            ('bigger', Icons.zoom_out_map, 'Agrandir le cadre'),
            ('smaller', Icons.zoom_in_map, 'Réduire le cadre'),
            ('delete', Icons.delete_outline, 'Retirer le renvoi'),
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
    final box = (
      left: link.left,
      top: link.top,
      width: link.width,
      height: link.height,
    );
    switch (action) {
      case 'move':
        setState(() {
          _stopMoving();
          _movingLink = link;
        });
      case 'bigger':
        await _links.updateBox(link.id, scaledBox(box, 1.25));
      case 'smaller':
        await _links.updateBox(link.id, scaledBox(box, 0.8));
      case 'delete':
        await _removeLink(view, link);
    }
  }

  Future<void> _removeLink(_StepView view, StepLink link) async {
    await _links.deleteLink(link.id);
    if (!mounted) return;
    _snack(
      'Renvoi ${view.linkLabel(link)} retiré',
      onUndo: () => _links.restoreLink(link),
    );
  }

  /// Boxes the colour marker touched, centred on the touch.
  Future<void> _addMark(_StepView view, Offset point) async {
    final swatch = view.swatches.where((s) => s.id == _swatchId).firstOrNull;
    if (swatch == null) {
      _snack('Choisissez d’abord une couleur dans la palette, à droite.');
      return;
    }
    final size = markSizeFor(swatch.id, view.rows);
    await _repo.addColourMark(
      stepId: view.step.step.id,
      pageId: view.zone.pageId,
      swatchId: swatch.id,
      left: (point.dx - size.width / 2).clamp(0.0, 1 - size.width),
      top: (point.dy - size.height / 2).clamp(0.0, 1 - size.height),
      width: size.width,
      height: size.height,
    );
  }

  /// Places the part typed on the pad at the point touched, then asks its
  /// colours. A part not declared is added only if Eric agrees.
  Future<void> _placeTyped(_StepView view, Offset point) async {
    final typed = _typed(view);
    if (typed == null) {
      _snack('Tapez d’abord le numéro de la pièce, à droite.');
      return;
    }
    var partId = typed.part?.id;
    if (partId == null) {
      final add = await showConfirmDialog(
        context,
        title: '${typed.reference} n’est pas déclarée',
        message:
            'La pièce ${typed.reference} ne figure pas dans l’onglet '
            '« 4 Pièces ». L’ajouter à la maquette ?',
        confirmLabel: 'Ajouter ${typed.reference}',
      );
      if (!add || !mounted) return;
      final sprue = typed.sprue;
      partId = await ref
          .read(partsRepositoryProvider)
          .ensurePart(
            view.kit.id,
            sprue != null && isLetterSprue(sprue.name)
                ? typed.reference
                : _digits,
            sprueName: sprue?.name,
          );
    }
    if (!mounted) return;
    final existing = view.parts
        .where(
          (p) => p.part.id == partId && p.placement.pageId == view.zone.pageId,
        )
        .firstOrNull;
    if (existing != null) {
      setState(() => _digits = '');
      if (_nearReference(view, existing, point)) {
        await _editPlaced(existing);
      } else {
        await _addOtherReference(existing, point);
      }
      return;
    }
    final result = await showColourSelector(
      context,
      partLabel: typed.reference,
      stepNumber: view.step.step.number,
      steps: view.paintSteps,
      swatches: view.swatches,
      looks: view.looks,
      paintNames: view.paintNames,
      proposed: nearSwatches(
        stepId: view.step.step.id,
        pageId: view.zone.pageId,
        point: (x: point.dx, y: point.dy),
        marks: view.marks,
        pageRatio: view.pageRatio,
      ),
    );
    if (result is! ColoursChosen) return;
    final id = await _repo.placePart(
      stepId: view.step.step.id,
      pageId: view.zone.pageId,
      partId: partId,
      x: point.dx,
      y: point.dy,
    );
    await _repo.setColours(id, result.swatchIds, paintAfter: result.paintAfter);
    if (mounted) setState(() => _digits = '');
    await _boxLabel(id, typed.reference);
  }

  /// Whether [point] is on one of the printed references of [placed]
  /// already entered (3 % of the page width around it).
  bool _nearReference(_StepView view, PlacedPart placed, Offset point) {
    bool near(double x, double y) {
      final dx = point.dx - x;
      final dy = (point.dy - y) / view.pageRatio;
      return dx * dx + dy * dy < 0.03 * 0.03;
    }

    return near(placed.placement.x, placed.placement.y) ||
        placed.labels.any((l) => near(l.x, l.y));
  }

  /// The part is printed once more in the step ("A7" left and right): one
  /// more reference for its placement, boxed for the training export.
  Future<void> _addOtherReference(PlacedPart placed, Offset point) async {
    final store = await ref.read(photoStoreProvider.future);
    final (id, box) = await _repo.addLabel(
      placed.placement.id,
      point.dx,
      point.dy,
      store,
    );
    if (!mounted) return;
    final rank = placed.labels.length + 2;
    _snack(
      box == null
          ? '${rank}e repère de ${placed.partLabel} ajouté, mais son numéro '
                'imprimé est introuvable à cet endroit.'
          : '${rank}e repère de ${placed.partLabel} ajouté : ses couleurs '
                'restent celles de la pièce.',
      onUndo: () => _repo.deleteLabel(id),
    );
  }

  /// Another printed reference of a placed part touched: removing it.
  Future<void> _tapOtherReference(
    PlacedPart placed,
    PlacementLabel label,
  ) async {
    final remove = await showConfirmDialog(
      context,
      title: 'Autre repère de ${placed.partLabel}',
      message:
          'La pièce ${placed.partLabel} est imprimée une fois de plus dans '
          'l’étape. Ses couleurs se règlent en touchant son repère principal.',
      confirmLabel: 'Retirer ce repère',
    );
    if (!remove || !mounted) return;
    await _repo.deleteLabel(label.id);
    _snack(
      'Repère de ${placed.partLabel} retiré',
      onUndo: () => _repo.restoreLabel(label, placed.placement.id),
    );
  }

  /// Boxes the printed reference of a part just placed or moved, for the
  /// training export (brick 7e); says so when none is found at the point.
  Future<void> _boxLabel(int placementId, String reference) async {
    final store = await ref.read(photoStoreProvider.future);
    final box = await _repo.boxLabel(placementId, store);
    if (box == null && mounted) {
      _snack(
        'Repère imprimé de $reference introuvable à cet endroit. Pour '
        'l’export, touchez la pièce, « Déplacer », puis son numéro imprimé.',
      );
    }
  }

  /// Colours of a placed part, or changing, moving or removing it.
  Future<void> _editPlaced(PlacedPart placed) async {
    final view = _view;
    if (view == null) return;
    if (_moving != null) {
      setState(() => _moving = null);
      return;
    }
    final current = {for (final c in placed.colours) c.swatchId};
    final result = await showColourSelector(
      context,
      partLabel: placed.partLabel,
      stepNumber: view.step.step.number,
      steps: view.paintSteps,
      paintAfter: {
        for (final c in placed.colours)
          c.swatchId: view.afterStep(c.paintAfterStepId),
      },
      swatches: view.swatches,
      looks: view.looks,
      paintNames: view.paintNames,
      selected: current,
      // A part left without colour gets the marks near it proposed.
      proposed: current.isNotEmpty
          ? const {}
          : nearSwatches(
              stepId: placed.placement.stepId,
              pageId: placed.placement.pageId,
              point: (x: placed.placement.x, y: placed.placement.y),
              marks: view.marks,
              pageRatio: view.pageRatio,
            ),
      placed: true,
    );
    if (!mounted) return;
    switch (result) {
      case null:
        return;
      case ColoursChosen(:final swatchIds, :final paintAfter):
        await _repo.setColours(
          placed.placement.id,
          swatchIds,
          paintAfter: paintAfter,
        );
      case PlacedActionChosen(action: PlacedAction.changePart):
        final picked = await showPartPicker(
          context,
          title: 'Pièce à la place de ${placed.partLabel}',
          sprues: view.sprues,
          parts: view.declared,
          initialReference: placed.part.reference,
          initialSprueId: placed.part.sprueId,
        );
        if (picked != null) {
          await _repo.changePart(
            view.kit.id,
            placed.placement,
            picked.reference,
            sprue: picked.sprue,
          );
        }
      case PlacedActionChosen(action: PlacedAction.move):
        setState(() {
          _stopMoving();
          _moving = placed;
        });
      case PlacedActionChosen(action: PlacedAction.remove):
        await _repo.deletePlacement(placed.placement.id);
        _snack(
          '${placed.partLabel} retirée de l’étape',
          onUndo: () => _restore(placed),
        );
    }
  }

  /// Puts back a placed part removed, with its colours as they were.
  Future<void> _restore(PlacedPart placed) async {
    final id = await _repo.placePart(
      stepId: placed.placement.stepId,
      pageId: placed.placement.pageId,
      partId: placed.part.id,
      x: placed.placement.x,
      y: placed.placement.y,
    );
    for (final c in placed.colours) {
      await _repo.addColour(
        id,
        c.swatchId,
        painted: c.isPainted,
        paintAfterStepId: c.paintAfterStepId,
      );
    }
    final p = placed.placement;
    await _repo.setLabelBox(id, switch ((
      p.labelLeft,
      p.labelTop,
      p.labelWidth,
      p.labelHeight,
    )) {
      (final l?, final t?, final w?, final h?) => (
        left: l,
        top: t,
        width: w,
        height: h,
      ),
      _ => null,
    });
    for (final label in placed.labels) {
      await _repo.restoreLabel(label, id);
    }
  }

  /// A colour mark touched: change its colour, its size, or remove it.
  Future<void> _tapMark(ColourMark mark) async {
    final view = _view;
    if (view == null) return;
    final swatch = view.swatches
        .where((s) => s.id == mark.swatchId)
        .firstOrNull;
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          'Repère de la ${swatch == null ? 'couleur' : _swatchTitle(swatch)}',
        ),
        children: [
          for (final (value, icon, label) in [
            if (mark.paintAfterStepId == null)
              ('after', Icons.build_outlined, 'Peindre après montage…')
            else
              ('before', Icons.format_paint_outlined, 'Peindre avant montage'),
            ('swatch', Icons.palette_outlined, 'Changer la couleur'),
            ('move', Icons.open_with, 'Déplacer le repère'),
            ('bigger', Icons.zoom_out_map, 'Agrandir le cadre'),
            ('smaller', Icons.zoom_in_map, 'Réduire le cadre'),
            ('delete', Icons.delete_outline, 'Retirer le repère'),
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
      case 'after':
        final stepId = await _choosePaintStep(view);
        if (stepId != null) await _repo.setMarkPaintAfter(mark.id, stepId);
      case 'before':
        await _repo.setMarkPaintAfter(mark.id, null);
      case 'move':
        setState(() {
          _stopMoving();
          _movingMark = mark;
        });
      case 'swatch':
        final id = await _chooseSwatch(view.swatches, mark.swatchId);
        if (id != null) await _repo.updateColourMark(mark.id, swatchId: id);
      case 'bigger' || 'smaller':
        final factor = action == 'bigger' ? 1.25 : 0.8;
        final width = (mark.width * factor).clamp(0.005, 0.3);
        final height = (mark.height * factor).clamp(0.005, 0.3);
        await _repo.updateColourMark(
          mark.id,
          box: (
            left: (mark.left + (mark.width - width) / 2).clamp(0.0, 1 - width),
            top: (mark.top + (mark.height - height) / 2).clamp(0.0, 1 - height),
            width: width,
            height: height,
          ),
        );
      case 'delete':
        await _repo.deleteColourMark(mark.id);
        _snack(
          'Repère retiré',
          onUndo: () => _repo.addColourMark(
            stepId: mark.stepId,
            pageId: mark.pageId,
            swatchId: mark.swatchId,
            left: mark.left,
            top: mark.top,
            width: mark.width,
            height: mark.height,
          ),
        );
    }
  }

  /// After which step a mark is painted: this one or a later one.
  Future<int?> _choosePaintStep(_StepView view) {
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Peindre après montage'),
        children: [
          for (final step in view.paintSteps)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, step.id),
              child: SizedBox(
                height: kMinTouchTarget,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    step.id == view.step.step.id
                        ? 'À la fin de cette étape (${step.number})'
                        : 'Après l’étape ${step.number}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// « Toute l'étape après montage », or back to before when all are.
  Future<void> _toggleStepAfter(_StepView view) async {
    final after = !view.allAfter;
    final snapshot = await _repo.setStepPaintAfter(view.step.step.id, after);
    if (!mounted) return;
    _snack(
      after
          ? 'Étape ${view.step.step.number} : tout se peint après montage'
          : 'Étape ${view.step.step.number} : tout se peint avant montage',
      onUndo: () => _repo.restorePaintAfter(snapshot),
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
      _snack('$name vérifié${step.step.kind == StepKind.marking ? '' : 'e'}');
    } else {
      _snack(
        '$name vérifié${step.step.kind == StepKind.marking ? '' : 'e'} : '
        'c’était la dernière étape.',
      );
    }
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
          if (paintNameAfterCode(s.manualCode, paint.paint.name) case final name
              when name.isNotEmpty)
            s.id: name,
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
    // The final markings come after the assembly steps (brick 10).
    final steps = [
      ...assembly,
      ...?ref.watch(markingStepsProvider(kitId)).value,
    ];
    final decals = ref.watch(placedDecalsProvider(kitId)).value ?? const [];
    final sheets =
        ref.watch(decalSheetsProvider(kitId)).value ?? const <DecalSheet>[];
    final allSwatches = ref.watch(swatchesProvider(kitId)).value ?? const [];
    final placed = ref.watch(placedPartsProvider(kitId)).value ?? const [];
    final marks = ref.watch(colourMarksProvider(kitId)).value ?? const [];
    final links = ref.watch(stepLinksProvider(kitId)).value ?? const [];
    final rows = ref.watch(colourTableRowsProvider(kitId)).value ?? const [];
    final declared = ref.watch(partsProvider(kitId)).value ?? const <Part>[];
    final sprues = ref.watch(spruesProvider(kitId)).value ?? const <Sprue>[];
    final store = ref.watch(photoStoreProvider).value;
    // Rebuild when the paints behind the swatch colours change.
    ref.watch(catalogProvider);
    ref.watch(matchesProvider);
    if (kit == null) return const Scaffold();

    final schemes = schemesOf(allSwatches, kit.scheme);
    final scheme = schemes.contains(kit.scheme)
        ? kit.scheme
        : schemes.firstOrNull;
    final swatches = swatchesOfScheme(allSwatches, scheme);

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
        : _StepView(
            kit: kit,
            step: step,
            zone: zone,
            page: page,
            swatches: swatches,
            looks: _looks(allSwatches),
            paintNames: _paintNames(allSwatches),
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
          );
    _view = view;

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
                                              if (_tool == _Tool.notes)
                                                Positioned(
                                                  left: 12,
                                                  top: 12,
                                                  bottom: 12,
                                                  child: Align(
                                                    alignment:
                                                        Alignment.topLeft,
                                                    child: _notesBar(page),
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

  Widget _pageView(_StepView view, ManualPage page, PhotoStore store) {
    final zone = view.zone;
    final writing = _tool == _Tool.notes;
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
      onTapLink: _toolOf(view) == _Tool.step ? _tapLink : null,
      decals: [
        for (final d in view.decals)
          if (d.placement.pageId == zone.pageId)
            (decal: d, note: view.linkNote(d)),
      ],
      onTapDecal: _toolOf(view) == _Tool.decal ? _tapDecal : null,
      highlightedDecalId: _movingDecal?.id,
      highlightedMarkId: _movingMark?.id,
      highlightedLinkId: _movingLink?.id,
      looks: view.looks,
      strokes: _showNotes || writing ? _notes.strokesOf(page) : const [],
      notes: writing
          ? NotesInput(
              tool: _noteTool,
              color: _noteColor,
              onChanged: (strokes) => setState(() => _notes.set(page, strokes)),
            )
          : null,
      highlightedId: _moving?.placement.id,
      onTapPage: _tapPage,
      onTapPlacement: (colour) => _editPlaced(
        view.parts.firstWhere((p) => p.placement.id == colour.placement.id),
      ),
      onTapPart: _editPlaced,
      onTapLabel: _tapOtherReference,
      // With the "Pièce" tool, a touch on a mark places the part.
      onTapMark: _toolOf(view) == _Tool.swatch ? _tapMark : null,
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
    _StepView view,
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
        if (view.verified) ...[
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
                _stopMoving();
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
          label: 'Mes notes',
          value: _showNotes,
          onChanged: (v) => setState(() => _showNotes = v),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          onPressed: () => openKitTab(context, widget.kitId, PrepStep.sprues),
          icon: const Icon(Icons.view_module_outlined),
          tooltip: 'Pièces de la maquette',
        ),
      ],
    );
  }

  /// What to do next on the page, one line.
  Widget _hint(_StepView view) {
    final swatch = view.swatches.where((s) => s.id == _swatchId).firstOrNull;
    final typed = _typed(view);
    final movingText = switch ((
      _moving,
      _movingMark,
      _movingLink,
      _movingDecal,
    )) {
      (final moving?, _, _, _) =>
        'Touchez le nouvel emplacement de la pièce ${moving.partLabel}.',
      (_, final mark?, _, _) =>
        'Touchez le nouvel emplacement du repère de la couleur '
            '${view.looks[mark.swatchId]?.number ?? ''}.',
      (_, _, final link?, _) =>
        'Touchez le nouvel emplacement du renvoi ${view.linkLabel(link)}.',
      (_, _, _, final decal?) =>
        'Touchez le nouvel emplacement du décalque ${decal.number}.',
      _ => null,
    };
    final current = view.step.step.number;
    final decalNumber = normalizeDecalNumber(_decalDigits);
    final sheet = _sheetOf(view);
    final decalScheme = _decalSchemeOf(view);
    final decalWhere = [
      if (sheet != null) 'planche ${sheetLabel(sheet, view.sheets)}',
      if (!view.marking)
        decalScheme == null ? 'tous schémas' : 'schéma $decalScheme',
    ].join(', ');
    final (text, icon, background, colour) = switch ((
      movingText,
      _toolOf(view),
    )) {
      (final moving?, _) => (
        moving,
        Icons.open_with,
        AppColors.toCheck,
        AppColors.toCheckText,
      ),
      (null, _Tool.swatch) => (
        swatch == null
            ? 'Choisissez une couleur à droite, puis touchez chacun de ses '
                  'repères imprimés dans l’étape.'
            : 'Touchez chaque repère de la ${_swatchTitle(swatch)} '
                  'imprimé dans l’étape.',
        Icons.touch_app_outlined,
        AppColors.background,
        AppColors.textSecondary,
      ),
      (null, _Tool.part) => (
        typed == null
            ? 'Tapez le numéro de la pièce à droite, puis touchez son repère '
                  'imprimé sur la page.'
            : 'Touchez le repère imprimé de la pièce ${typed.reference}.',
        Icons.touch_app_outlined,
        AppColors.background,
        AppColors.textSecondary,
      ),
      (null, _Tool.step) => (
        current <= 1
            ? 'L’étape 1 ne reprend aucune étape.'
            : _stepDigits.isEmpty
            ? 'Tapez le numéro de l’étape reprise à droite, puis touchez son '
                  'renvoi imprimé sur la page.'
            : 'Touchez le renvoi imprimé de l’étape $_stepDigits sur la page.'
                  '${view.links.isEmpty ? '' : ' Un second renvoi est possible.'}',
        Icons.touch_app_outlined,
        AppColors.background,
        AppColors.textSecondary,
      ),
      (null, _Tool.decal) => (
        decalNumber.isEmpty
            ? 'Tapez le numéro du décalque à droite, puis touchez son repère '
                  'imprimé sur la page.'
            : 'Touchez le repère imprimé du décalque $decalNumber'
                  '${decalWhere.isEmpty ? '' : ' ($decalWhere)'}.',
        Icons.touch_app_outlined,
        AppColors.background,
        AppColors.textSecondary,
      ),
      (null, _Tool.notes) => (
        'Le stylet écrit sur la page. Le doigt déplace et zoome.',
        Icons.edit_outlined,
        AppColors.background,
        AppColors.textSecondary,
      ),
    };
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

  Widget _panel(_StepView? view, List<StepWithZones> steps, int stepIndex) {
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
                    child: FilterTabs<_Tool>(
                      options: [
                        if (!view.marking) ...const [
                          FilterOption(_Tool.swatch, 'Peinture'),
                          FilterOption(_Tool.part, 'Pièce'),
                          FilterOption(_Tool.step, 'Étape'),
                        ],
                        const FilterOption(_Tool.decal, 'Décal'),
                        const FilterOption(_Tool.notes, 'Notes'),
                      ],
                      selected: _toolOf(view),
                      onSelected: (tool) => setState(() {
                        _tool = tool;
                        _stopMoving();
                        // Notes are written where they can be seen.
                        if (tool == _Tool.notes) _showNotes = true;
                      }),
                    ),
                  ),
                if (view != null && view.marking)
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
                  if (_toolOf(view) == _Tool.notes && !view.marking)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Couleurs de la notice',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  switch (_toolOf(view)) {
                    _Tool.part => _keypad(view),
                    _Tool.step => _stepKeypad(view),
                    _Tool.decal => _decalTool(view),
                    _ when view.marking => const SizedBox.shrink(),
                    _ => _palette(view),
                  },
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  if (view.marking)
                    ..._markingList(view)
                  else
                    ..._stepList(view),
                ],
              ],
            ),
          ),
          if (view != null)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderLight)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _stepSummary(view),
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

  Widget _palette(_StepView view) {
    if (view.swatches.isEmpty) {
      return const Text(
        'Ajoutez d’abord les couleurs de la notice dans l’onglet '
        '« 3 Couleurs ».',
        style: TextStyle(color: AppColors.textSecondary),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in view.swatches)
          _SwatchButton(
            swatch: s,
            look: view.looks[s.id],
            paintName: view.paintNames[s.id],
            selected: s.id == _swatchId,
            onTap: () =>
                setState(() => _swatchId = s.id == _swatchId ? null : s.id),
          ),
      ],
    );
  }

  Widget _keypad(_StepView view) {
    final typed = _typed(view);
    final plain = view.kit.partNumbering != PartNumbering.bySprue;
    return PartKeypad(
      sprues: plain ? const [] : view.sprues,
      sprue: _sprueOf(view)?.name,
      digits: _digits,
      reference: typed?.reference,
      declared: typed?.part != null,
      onSprue: (name) => setState(() => _sprue = name),
      onKey: (key) =>
          setState(() => _digits = PartKeypad.applyKey(_digits, key)),
    );
  }

  /// Pad of the "Étape" tool: the number of the step taken up.
  Widget _stepKeypad(_StepView view) {
    final current = view.step.step.number;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Étape reprise',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        PartKeypad(
          sprues: const [],
          sprue: null,
          digits: _stepDigits,
          reference: _stepDigits.isEmpty ? null : '↩ $_stepDigits',
          declared: true,
          placeholder: current <= 1
              ? 'Aucune étape avant'
              : 'Numéro de l’étape reprise',
          hint: switch (current) {
            <= 1 => null,
            2 => 'étape 1',
            _ => 'étapes 1 à ${current - 1}',
          },
          enabled: current > 1,
          onSprue: (_) {},
          onKey: (key) => setState(
            () => _stepDigits = PartKeypad.applyKey(_stepDigits, key),
          ),
        ),
      ],
    );
  }

  /// What the step holds, always in view: parts, marks, marks to check.
  Widget _stepSummary(_StepView view) {
    if (view.marking) {
      return Text(
        'Ce marquage : ${plural(view.decals.length, 'décalque')}',
        style: const TextStyle(fontSize: 14),
      );
    }
    final loose = marksWithoutPart(view.marks, view.parts).length;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text:
                'Cette étape : ${plural(view.parts.length, 'pièce')}, '
                '${plural(view.marks.length, 'repère')}'
                '${view.decals.isEmpty ? '' : ', ${plural(view.decals.length, 'décalque')}'}',
          ),
          if (loose > 0)
            TextSpan(
              text:
                  ' · ${plural(loose, 'repère')} sans pièce, '
                  'à vérifier',
              style: const TextStyle(
                color: AppColors.toCheckText,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      style: const TextStyle(fontSize: 14),
    );
  }

  /// The step's placed parts and its marks with no part ("à vérifier").
  List<Widget> _stepList(_StepView view) {
    final parts = [...view.parts]
      ..sort((a, b) => comparePartReferences(a.partLabel, b.partLabel));
    final loose = marksWithoutPart(view.marks, view.parts);
    return [
      Text('Dans cette étape', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(
        '${plural(parts.length, 'pièce')} · '
        '${plural(view.marks.length, 'repère')} de couleur'
        '${view.decals.isEmpty ? '' : ' · ${plural(view.decals.length, 'décalque')}'}',
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      // Ergonomics lot 6: the whole step painted after assembly, or back.
      if (view.hasColours)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: UnderlineButton(
            onPressed: () => _toggleStepAfter(view),
            label: view.allAfter
                ? 'Toute l’étape avant montage'
                : 'Toute l’étape après montage',
          ),
        ),
      const SizedBox(height: 8),
      // Ergonomics lot 7: steps taken up, and a step starting apart.
      for (final link in view.links)
        _LinkRow(
          label: view.linkLabel(link),
          title: switch (view.stepNumbers[link.fromStepId]) {
            final n? => 'Reprend l’étape $n',
            null => 'Étape reprise disparue',
          },
          note: isOutOfOrder(link, view.stepNumbers)
              ? 'à vérifier : elle ne vient plus avant'
              : null,
          onTap: switch (view.stepNumbers[link.fromStepId]) {
            final n? => () => _goToStep(n - 1),
            null => null,
          },
          onRemove: () => _removeLink(view, link),
        ),
      if (view.step.step.number > 1)
        _SubassemblyBox(
          value: view.step.step.startsSubassembly,
          onChanged: (starts) =>
              _links.setStartsSubassembly(view.step.step.id, starts),
        ),
      if (parts.isEmpty &&
          loose.isEmpty &&
          view.links.isEmpty &&
          view.decals.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Rien de posé sur cette étape.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      for (final p in parts)
        _EntryRow(
          title: p.partLabel,
          looks: [for (final c in p.colours) ?view.looks[c.swatchId]],
          note: p.colours.isEmpty ? 'sans peinture' : _afterText(view, p),
          onTap: () => _editPlaced(p),
        ),
      for (final m in loose)
        _EntryRow(
          title: 'Repère sans pièce',
          looks: [?view.looks[m.swatchId]],
          note: ['à vérifier', ?view.afterNote(m.paintAfterStepId)].join(' · '),
          toCheck: true,
          onTap: () => _tapMark(m),
        ),
      // Brick 10b: the decals, apart from the parts.
      if (view.decals.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          'Décalques',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
        ..._decalRows(view, view.decals),
      ],
    ];
  }

  /// The "Décal" tool: sheet, scheme (not on a marking page), number pad.
  Widget _decalTool(_StepView view) {
    final sheet = _sheetOf(view);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            if (view.sheets.isNotEmpty)
              FilterGroup(
                title: 'Planche',
                child: FilterTabs<int>(
                  options: [
                    for (final s in view.sheets)
                      FilterOption(s.id, sheetLabel(s, view.sheets)),
                  ],
                  selected: sheet?.id ?? -1,
                  onSelected: (id) => setState(() => _sheetId = id),
                ),
              ),
            if (!view.marking)
              FilterGroup(
                title: 'Schéma',
                child: FilterTabs<String?>(
                  options: [
                    const FilterOption(null, 'Tous'),
                    for (final s in view.schemes) FilterOption(s, s),
                  ],
                  selected: _decalSchemeOf(view),
                  onSelected: (s) => setState(() => _decalScheme = s),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        DecalKeypad(
          number: _decalDigits,
          status: _decalStatus(view, sheet),
          onKey: (key) => setState(
            () => _decalDigits = DecalKeypad.applyKey(_decalDigits, key),
          ),
          onKeyboard: _typeDecalNumber,
        ),
        if (!view.marking)
          const Text(
            'Les décalques passent après la peinture de l’étape.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
      ],
    );
  }

  /// « Clavier »: any decal number (`A12`, `KB-3`) typed on the tablet's
  /// keyboard, starting from the one on the pad.
  Future<void> _typeDecalNumber() async {
    final typed = await showDialog<String>(
      context: context,
      builder: (context) => _DecalNumberDialog(initial: _decalDigits),
    );
    if (typed == null || !mounted) return;
    setState(() => _decalDigits = normalizeDecalNumber(typed));
  }

  /// What the number typed is on its sheet: « nouveau sur la planche »,
  /// « posé ét. 5 », « déjà posé ».
  String? _decalStatus(_StepView view, DecalSheet? sheet) {
    final number = normalizeDecalNumber(_decalDigits);
    if (number.isEmpty) return null;
    final same = [
      for (final d in view.allDecals)
        if (sameDecalNumber(d.number, number) &&
            (sheet == null || d.sheet.id == sheet.id))
          d,
    ];
    if (same.isEmpty) return 'nouveau sur la planche';
    final steps = {
      for (final d in same) ?view.stepNumbers[d.placement.stepId],
    }.toList()..sort();
    return steps.isEmpty ? 'déjà posé' : 'posé ét. ${steps.first}';
  }

  /// The decals of a marking: counted once (linked to a step) or its own.
  List<Widget> _markingList(_StepView view) {
    final linked = view.decals.where((d) => d.linked).length;
    final own = view.decals.length - linked;
    final pages = view.step.zones.length > 1 ? 'ces pages' : 'cette page';
    Widget line(String label, int value) => SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              'Sur $pages',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Text(plural(view.decals.length, 'décalque')),
        ],
      ),
      const SizedBox(height: 4),
      line('Reliés à une étape', linked),
      line('Propres au marquage final', own),
      const SizedBox(height: 4),
      Text(
        own == 0
            ? 'Rien à poser au marquage final pour l’instant.'
            : 'La séance du marquage final ne listera que '
                  '${own == 1 ? 'le décalque propre' : 'les $own décalques propres'} '
                  'à $pages.',
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      if (view.decals.isNotEmpty) ...[
        const SizedBox(height: 8),
        ..._decalRows(view, view.decals),
      ],
    ];
  }

  /// One line per decal (sheet, number, scheme), « ×2 » for several
  /// copies; touched: its marker's actions; « Retirer » takes one off.
  List<Widget> _decalRows(_StepView view, List<PlacedDecal> decals) {
    final groups = <String, List<PlacedDecal>>{};
    for (final d in decals) {
      final note = view.linkNote(d);
      groups
          .putIfAbsent(
            '${d.sheet.id}|${d.number}|${d.placement.scheme}|$note',
            () => [],
          )
          .add(d);
    }
    final ordered = groups.values.toList()
      ..sort((a, b) {
        final bySheet = a.first.sheet.id.compareTo(b.first.sheet.id);
        return bySheet != 0
            ? bySheet
            : compareDecalNumbers(a.first.number, b.first.number);
      });
    return [
      for (final group in ordered)
        _DecalRow(
          number: group.first.number,
          title: [
            sheetLabel(group.first.sheet, view.sheets),
            if (!view.marking)
              group.first.placement.scheme == null
                  ? 'tous schémas'
                  : 'schéma ${group.first.placement.scheme}',
            ?view.linkNote(group.first),
            if (group.length > 1) '×${group.length}',
          ].join(' · '),
          greyed: group.first.linked,
          onTap: () => _tapDecal(group.first),
          onRemove: () => _removeDecal(group.last),
        ),
    ];
  }
}

/// The decal number typed freely on the tablet's keyboard.
class _DecalNumberDialog extends StatefulWidget {
  const _DecalNumberDialog({required this.initial});

  final String initial;

  @override
  State<_DecalNumberDialog> createState() => _DecalNumberDialogState();
}

class _DecalNumberDialogState extends State<_DecalNumberDialog> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _done() => Navigator.pop(context, _controller.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Numéro du décalque'),
      content: SizedBox(
        width: 320,
        child: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: DecalKeypad.maxLength,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            hintText: '14a, A12, KB-3…',
            helperText: 'Tel qu’imprimé sur la planche.',
          ),
          onSubmitted: (_) => _done(),
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        FilledButton(onPressed: _done, child: const Text('OK')),
      ],
    );
  }
}

/// A decal in the step's list: diamond, « Boîte · schéma B · ×2 » and
/// « Retirer ».
class _DecalRow extends StatelessWidget {
  const _DecalRow({
    required this.number,
    required this.title,
    required this.greyed,
    required this.onTap,
    required this.onRemove,
  });

  final String number;
  final String title;
  final bool greyed;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: kMinTouchTarget),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  DecalDiamond(number: number, size: 32, greyed: greyed),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        color: greyed
                            ? AppColors.textSecondary
                            : AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        UnderlineButton(onPressed: onRemove, label: 'Retirer'),
      ],
    );
  }
}

/// A step reference in the step's list: « ↩ 8 Reprend l'étape 8 »
/// (touched: on to step 8) and « Retirer ».
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.label,
    required this.title,
    required this.onTap,
    required this.onRemove,
    this.note,
  });

  final String label;
  final String title;
  final String? note;
  final VoidCallback? onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final toCheck = note != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: toCheck ? AppColors.toCheck : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: kMinTouchTarget),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.text,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(fontSize: 15)),
                            if (note case final note?)
                              Text(
                                note,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.toCheckText,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            UnderlineButton(onPressed: onRemove, label: 'Retirer'),
          ],
        ),
      ),
    );
  }
}

/// « Sous-ensemble à part »: the step starts from loose parts instead of
/// going on from the step before.
class _SubassemblyBox extends StatelessWidget {
  const _SubassemblyBox({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: value,
              activeColor: AppColors.text,
              onChanged: (v) => onChanged(v ?? false),
            ),
            const SizedBox(width: 4),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sous-ensemble à part',
                      style: TextStyle(fontSize: 15),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'L’étape part de pièces en vrac, sans continuer l’étape '
                      'précédente.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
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

/// When a placed part's colours are painted, if not all before: one note
/// when they share it, « 1 après montage » style otherwise.
String? _afterText(_StepView view, PlacedPart placed) {
  final notes = [
    for (final c in placed.colours) view.afterNote(c.paintAfterStepId),
  ];
  if (notes.every((n) => n == null)) return null;
  if (notes.toSet().length == 1) return notes.first;
  final after = notes.nonNulls.length;
  return '$after sur ${notes.length} après montage';
}

/// One line of the step's list: a placed part with its colours, or a mark
/// with no part (to check).
class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.title,
    required this.looks,
    required this.onTap,
    this.note,
    this.toCheck = false,
  });

  final String title;
  final List<SwatchLook> looks;
  final String? note;
  final bool toCheck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: toCheck ? AppColors.toCheck : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: kMinTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: toCheck ? AppColors.toCheckText : AppColors.text,
                    ),
                  ),
                ),
                for (final look in looks) ...[
                  SwatchDot(number: look.number, color: look.color, size: 26),
                  const SizedBox(width: 4),
                ],
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      note!,
                      style: TextStyle(
                        fontSize: 13,
                        color: toCheck
                            ? AppColors.toCheckText
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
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
