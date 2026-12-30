/// Tool « Étape » (lot 7): the number of an earlier step on the pad, then its
/// printed reference: the step takes up that sub-assembly.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show StepLink;
import '../../core/theme/app_theme.dart';
import '../steps/step_links.dart';
import 'part_keypad.dart';
import 'step_view.dart';
import 'placement_tool.dart';

class StepRefTool extends PlacementTool {
  StepRefTool(super.host);

  /// Number of the step taken up.
  String _digits = '';

  /// Step reference waiting for its new point.
  StepLink? _movingLink;

  int? get movingId => _movingLink?.id;

  StepLinkRepository get _links => ref.read(stepLinkRepositoryProvider);

  @override
  String get label => 'Étape';

  @override
  String hint(StepView view) => view.step.step.number <= 1
      ? 'L’étape 1 ne reprend aucune étape.'
      : _digits.isEmpty
      ? 'Tapez le numéro de l’étape reprise à droite, puis touchez son '
            'renvoi imprimé sur la page.'
      : 'Touchez le renvoi imprimé de l’étape $_digits sur la page.'
            '${view.links.isEmpty ? '' : ' Un second renvoi est possible.'}';

  @override
  String? movingHint(StepView view) => switch (_movingLink) {
    final link? =>
      'Touchez le nouvel emplacement du renvoi ${view.linkLabel(link)}.',
    null => null,
  };

  @override
  void cancelMove() => _movingLink = null;

  @override
  void clearTyped() => _digits = '';

  @override
  Future<void> moveTo(Offset point) async {
    final link = _movingLink;
    if (link == null) return;
    update(cancelMove);
    await _links.updateBox(
      link.id,
      boxAround(
        (x: point.dx, y: point.dy),
        (width: link.width, height: link.height),
      ),
    );
  }

  /// The step typed on the pad of the "Étape" tool is taken up here: its
  /// printed reference is boxed, centred on the touch.
  @override
  Future<void> tapPage(StepView view, Offset point) async {
    final current = view.step.step.number;
    final typed = int.tryParse(_digits);
    final refusal = stepLinkRefusal(
      typed: typed,
      current: current,
      stepCount: view.stepNumbers.length,
    );
    if (refusal != null) {
      snack(refusal);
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
  Future<void> tapLink(StepLink link) async {
    final view = this.view;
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
        update(() {
          stopMoving();
          _movingLink = link;
        });
      case 'bigger':
        await _links.updateBox(link.id, scaledBox(box, 1.25));
      case 'smaller':
        await _links.updateBox(link.id, scaledBox(box, 0.8));
      case 'delete':
        await removeLink(view, link);
    }
  }

  Future<void> removeLink(StepView view, StepLink link) async {
    await _links.deleteLink(link.id);
    if (!mounted) return;
    snack(
      'Renvoi ${view.linkLabel(link)} retiré',
      onUndo: () => _links.restoreLink(link),
    );
  }

  /// Pad of the "Étape" tool: the number of the step taken up.
  @override
  Widget panel(StepView view) {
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
          digits: _digits,
          reference: _digits.isEmpty ? null : '↩ $_digits',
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
          onKey: (key) =>
              update(() => _digits = PartKeypad.applyKey(_digits, key)),
        ),
      ],
    );
  }
}
