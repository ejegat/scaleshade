/// Tool « Pièce »: the part's number on the pad, then its printed reference;
/// its colours are chosen right after. A placed part touched has its colours
/// changed, or is moved, replaced or removed.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show Part, PartNumbering, PlacementLabel, Sprue;
import '../../core/database/parts_upkeep.dart' show partLabel;
import '../../core/files/photo_store.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../parts/parts_repository.dart' show partsRepositoryProvider;
import 'colour_selector_dialog.dart';
import 'guided_entry.dart';
import 'part_keypad.dart';
import 'part_picker_dialog.dart';
import 'placement_repository.dart';
import 'step_view.dart';
import 'placement_tool.dart';

/// The part typed on the pad: its name, the declared part when there is
/// one, and the sprue chosen.
typedef _TypedPart = ({String reference, Part? part, Sprue? sprue});

class PartTool extends PlacementTool {
  PartTool(super.host);

  /// Sprue and number on the pad.
  String? _sprue;
  String _digits = '';

  /// Placed part waiting for its new point after "Déplacer".
  PlacedPart? _moving;

  int? get movingId => _moving?.placement.id;

  PlacementRepository get _repo => ref.read(placementRepositoryProvider);

  @override
  String get label => 'Pièce';

  @override
  String hint(StepView view) => switch (_typed(view)) {
    null =>
      'Tapez le numéro de la pièce à droite, puis touchez son repère '
          'imprimé sur la page.',
    final typed => 'Touchez le repère imprimé de la pièce ${typed.reference}.',
  };

  @override
  String? movingHint(StepView view) => switch (_moving) {
    final moving? =>
      'Touchez le nouvel emplacement de la pièce ${moving.partLabel}.',
    null => null,
  };

  @override
  void cancelMove() => _moving = null;

  @override
  void clearTyped() => _digits = '';

  @override
  Future<void> moveTo(Offset point) async {
    final moving = _moving;
    if (moving == null) return;
    update(cancelMove);
    await _repo.movePlacement(moving.placement.id, point.dx, point.dy);
    await _boxLabel(moving.placement.id, moving.partLabel);
  }

  /// The sprue the pad works on: the one chosen, else the first declared.
  Sprue? _sprueOf(StepView view) {
    if (view.kit.partNumbering != PartNumbering.bySprue) return null;
    return view.sprues.where((s) => s.name == _sprue).firstOrNull ??
        view.sprues.firstOrNull;
  }

  /// The part typed on the pad; null while no number is typed.
  _TypedPart? _typed(StepView view) {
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

  /// Places the part typed on the pad at the point touched, then asks its
  /// colours. A part not declared is added only if Eric agrees.
  @override
  Future<void> tapPage(StepView view, Offset point) async {
    final context = this.context;
    final typed = _typed(view);
    if (typed == null) {
      snack('Tapez d’abord le numéro de la pièce, à droite.');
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
      if (!add || !context.mounted) return;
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
    if (!context.mounted) return;
    final existing = view.parts
        .where(
          (p) => p.part.id == partId && p.placement.pageId == view.zone.pageId,
        )
        .firstOrNull;
    if (existing != null) {
      update(() => _digits = '');
      if (_nearReference(view, existing, point)) {
        await edit(existing);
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
    if (context.mounted) update(() => _digits = '');
    await _boxLabel(id, typed.reference);
  }

  /// Whether [point] is on one of the printed references of [placed]
  /// already entered (3 % of the page width around it).
  bool _nearReference(StepView view, PlacedPart placed, Offset point) {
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
    snack(
      box == null
          ? '${rank}e repère de ${placed.partLabel} ajouté, mais son numéro '
                'imprimé est introuvable à cet endroit.'
          : '${rank}e repère de ${placed.partLabel} ajouté : ses couleurs '
                'restent celles de la pièce.',
      onUndo: () => _repo.deleteLabel(id),
    );
  }

  /// Another printed reference of a placed part touched: removing it.
  Future<void> tapOtherReference(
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
    snack(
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
      snack(
        'Repère imprimé de $reference introuvable à cet endroit. Pour '
        'l’export, touchez la pièce, « Déplacer », puis son numéro imprimé.',
      );
    }
  }

  /// Colours of a placed part, or changing, moving or removing it.
  Future<void> edit(PlacedPart placed) async {
    final context = this.context;
    final view = this.view;
    if (view == null) return;
    if (_moving != null) {
      update(() => _moving = null);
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
    if (!context.mounted) return;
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
        update(() {
          stopMoving();
          _moving = placed;
        });
      // Only in a variant (`RetouchTool`).
      case PlacedActionChosen(action: PlacedAction.reset):
        return;
      case PlacedActionChosen(action: PlacedAction.remove):
        await _repo.deletePlacement(placed.placement.id);
        snack(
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

  @override
  Widget panel(StepView view) {
    final typed = _typed(view);
    final plain = view.kit.partNumbering != PartNumbering.bySprue;
    return PartKeypad(
      sprues: plain ? const [] : view.sprues,
      sprue: _sprueOf(view)?.name,
      digits: _digits,
      reference: typed?.reference,
      declared: typed?.part != null,
      onSprue: (name) => update(() => _sprue = name),
      onKey: (key) => update(() => _digits = PartKeypad.applyKey(_digits, key)),
    );
  }
}
