/// Tool « Peinture »: a palette colour, then each of its markers printed in
/// the step; a mark touched is moved, sized, timed, changed or removed.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ColourMark, PaletteSwatch;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/swatch_dot.dart';
import '../steps/step_links.dart';
import 'guided_entry.dart';
import 'placement_repository.dart';
import 'step_page_view.dart';
import 'step_view.dart';
import 'placement_tool.dart';
import '../variants/variant_data.dart' show SwatchLabel;

class PaintTool extends PlacementTool {
  PaintTool(super.host);

  /// Colour chosen; stays from step to step.
  int? _swatchId;

  /// Colour mark waiting for its new point (lot 7).
  ColourMark? _movingMark;

  int? get movingId => _movingMark?.id;

  PlacementRepository get _repo => ref.read(placementRepositoryProvider);

  @override
  String get label => 'Peinture';

  @override
  String hint(StepView view) {
    final swatch = view.swatches.where((s) => s.id == _swatchId).firstOrNull;
    return swatch == null
        ? 'Choisissez une couleur à droite, puis touchez chacun de ses '
              'repères imprimés dans l’étape.'
        : 'Touchez chaque repère de la ${_swatchTitle(swatch)} '
              'imprimé dans l’étape.';
  }

  @override
  String? movingHint(StepView view) => switch (_movingMark) {
    final mark? =>
      'Touchez le nouvel emplacement du repère de la couleur '
          '${view.looks[mark.swatchId]?.number ?? ''}.',
    null => null,
  };

  @override
  void cancelMove() => _movingMark = null;

  @override
  Future<void> moveTo(Offset point) async {
    final mark = _movingMark;
    if (mark == null) return;
    update(cancelMove);
    await _repo.updateColourMark(
      mark.id,
      box: boxAround(
        (x: point.dx, y: point.dy),
        (width: mark.width, height: mark.height),
      ),
    );
  }

  String _swatchTitle(PaletteSwatch swatch) =>
      'couleur ${swatch.label} (${swatch.manualCode})';

  /// Boxes the colour marker touched, centred on the touch.
  @override
  Future<void> tapPage(StepView view, Offset point) async {
    final swatch = view.swatches.where((s) => s.id == _swatchId).firstOrNull;
    if (swatch == null) {
      snack('Choisissez d’abord une couleur dans la palette, à droite.');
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

  /// A colour mark touched: change its colour, its size, or remove it.
  Future<void> tapMark(ColourMark mark) async {
    final view = this.view;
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
        update(() {
          stopMoving();
          _movingMark = mark;
        });
      case 'swatch':
        final id = await _chooseSwatch(view, mark.swatchId);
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
        snack(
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
  Future<int?> _choosePaintStep(StepView view) {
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

  Future<int?> _chooseSwatch(StepView view, int current) {
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Nouvelle couleur'),
        children: [
          for (final s in view.swatches)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, s.id),
              child: SizedBox(
                height: kMinTouchTarget,
                child: Row(
                  children: [
                    SwatchDot(number: s.label, color: view.looks[s.id]?.color),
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

  /// The palette.
  @override
  Widget panel(StepView view) {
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
                update(() => _swatchId = s.id == _swatchId ? null : s.id),
          ),
      ],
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
      label: 'Couleur ${swatch.label}, ${swatch.manualCode}',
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
                SwatchDot(number: swatch.label, color: look?.color),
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
