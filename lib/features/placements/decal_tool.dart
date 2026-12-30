/// Tool « Décal » (brick 10b): sheet, scheme and number pad, then the printed
/// marker of the decal (linked to a step on a marking page); the actions of a
/// decal touched, the decals of the step's list and the marking's count.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show DecalSheet;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../steps/step_links.dart';
import 'decal_keypad.dart';
import 'decal_repository.dart';
import 'step_view.dart';
import 'placement_tool.dart';
import '../variants/variant_repository.dart';

class DecalTool extends PlacementTool {
  DecalTool(super.host);

  /// Sheet, scheme (null: all) and number; the sheet and scheme stay chosen
  /// from step to step.
  int? _sheetId;
  String? _scheme;
  String _digits = '';

  /// Decal placement waiting for its new point after "Déplacer".
  PlacedDecal? _movingDecal;

  int? get movingId => _movingDecal?.id;

  @override
  String get label => 'Décal';

  @override
  String hint(StepView view) {
    if (view.variantId != null && !_canLay(view)) {
      return 'Touchez un décalque pour ne pas le poser dans cette variante, '
          'ou pour le remettre.';
    }
    final number = normalizeDecalNumber(_digits);
    if (number.isEmpty) {
      return 'Tapez le numéro du décalque à droite, puis touchez son repère '
          'imprimé sur la page.';
    }
    final sheet = _sheetOf(view);
    final scheme = _decalSchemeOf(view);
    final where = [
      if (sheet != null) 'planche ${sheetLabel(sheet, view.sheets)}',
      if (!view.marking) scheme == null ? 'tous schémas' : 'schéma $scheme',
    ].join(', ');
    return 'Touchez le repère imprimé du décalque $number'
        '${where.isEmpty ? '' : ' ($where)'}.';
  }

  @override
  String? movingHint(StepView view) => switch (_movingDecal) {
    final decal? =>
      'Touchez le nouvel emplacement du décalque ${decal.number}.',
    null => null,
  };

  @override
  void cancelMove() => _movingDecal = null;

  @override
  void clearTyped() => _digits = '';

  @override
  Future<void> moveTo(Offset point) async {
    final decal = _movingDecal;
    if (decal == null) return;
    update(cancelMove);
    await _decals.updateBox(
      decal.id,
      boxAround(
        (x: point.dx, y: point.dy),
        (width: decal.box.width, height: decal.box.height),
      ),
    );
    final store = await ref.read(photoStoreProvider.future);
    await _decals.boxMarker(decal.id, point.dx, point.dy, store);
  }

  DecalRepository get _decals => ref.read(decalRepositoryProvider);

  /// The sheet of the "Décal" tool: the one chosen, else the first.
  DecalSheet? _sheetOf(StepView view) =>
      view.layableSheets.where((s) => s.id == _sheetId).firstOrNull ??
      view.layableSheets.firstOrNull;

  /// A variant lays only the decals of the sheets kept for it, on its
  /// marking pages (brick 9).
  bool _canLay(StepView view) =>
      view.variantId == null || (view.marking && view.layableSheets.isNotEmpty);

  /// The scheme a decal is laid for: the marking page's, else the one
  /// chosen when the kit still has it.
  String? _decalSchemeOf(StepView view) => view.marking
      ? view.step.step.scheme
      : view.schemes.contains(_scheme)
      ? _scheme
      : null;

  /// Lays the decal typed on the pad at the point touched; its printed
  /// number is boxed around the touch. On a marking page, a decal already
  /// laid at a step is linked to it, unless Eric lays another copy.
  @override
  Future<void> tapPage(StepView view, Offset point) async {
    if (!_canLay(view)) {
      snack(
        view.layableSheets.isEmpty
            ? 'Pour poser d’autres décalques, réservez une planche du commerce '
                  'à cette variante (fiche de la maquette).'
            : 'La planche de cette variante se pose sur sa page de marquage.',
      );
      return;
    }
    final number = normalizeDecalNumber(_digits);
    if (number.isEmpty) {
      snack('Tapez d’abord le numéro du décalque, à droite.');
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
      variantId: view.variantId,
      box: boxAround(
        (x: point.dx, y: point.dy),
        (width: decalBoxWidth, height: decalBoxWidth * view.pageRatio),
      ),
    );
    if (mounted) update(() => _digits = '');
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
  Future<void> tapDecal(PlacedDecal decal) async {
    final view = this.view;
    if (view == null) return;
    if (_isOriginals(view, decal)) return _toggleHidden(view, decal);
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
        update(() {
          stopMoving();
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

  /// In a variant, a decal of the original is only left out or laid.
  bool _isOriginals(StepView view, PlacedDecal decal) =>
      view.variantId != null && decal.placement.variantId == null;

  Future<void> _toggleHidden(StepView view, PlacedDecal decal) async {
    final repository = ref.read(variantRepositoryProvider);
    final variantId = view.variantId!;
    final hidden = view.colours!.isHiddenDecal(decal);
    // Both could be left out: its own marker, or the placement it follows.
    final ids = {
      ?decal.linkedTo,
      if (decal.linkedTo == null || hidden) decal.id,
    };
    Future<void> set(bool value) async {
      for (final id in ids) {
        await repository.setDecalHidden(variantId, id, value);
      }
    }

    await set(!hidden);
    snack(
      hidden
          ? 'Décalque ${decal.number} posé dans la variante'
          : 'Décalque ${decal.number} : pas posé dans la variante',
      onUndo: () => set(hidden),
    );
  }

  Future<void> _removeDecal(PlacedDecal decal) async {
    final removed = await _decals.deletePlacement(decal.id);
    if (!mounted || removed.isEmpty) return;
    final linked = removed.length - 1;
    snack(
      linked == 0
          ? 'Décalque ${decal.number} retiré'
          : 'Décalque ${decal.number} retiré, avec '
                '${linked == 1 ? '1 repère relié' : '$linked repères reliés'} '
                'au marquage final',
      onUndo: () => _decals.restore(removed),
    );
  }

  /// The "Décal" tool: sheet, scheme (not on a marking page), number pad.
  @override
  Widget panel(StepView view) {
    final sheet = _sheetOf(view);
    if (!_canLay(view)) {
      return Text(
        view.layableSheets.isEmpty
            ? 'La variante suit les décalques de l’original. Pour en poser '
                  'd’autres, réservez-lui une planche du commerce dans la '
                  'fiche de la maquette.'
            : 'La planche de cette variante se pose sur sa page de marquage, '
                  'après les étapes.',
        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            if (view.layableSheets.isNotEmpty)
              FilterGroup(
                title: 'Planche',
                child: FilterTabs<int>(
                  options: [
                    for (final s in view.layableSheets)
                      FilterOption(s.id, sheetLabel(s, view.sheets)),
                  ],
                  selected: sheet?.id ?? -1,
                  onSelected: (id) => update(() => _sheetId = id),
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
                  onSelected: (s) => update(() => _scheme = s),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        DecalKeypad(
          number: _digits,
          status: _decalStatus(view, sheet),
          onKey: (key) =>
              update(() => _digits = DecalKeypad.applyKey(_digits, key)),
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
      builder: (context) => _DecalNumberDialog(initial: _digits),
    );
    if (typed == null || !mounted) return;
    update(() => _digits = normalizeDecalNumber(typed));
  }

  /// What the number typed is on its sheet: « nouveau sur la planche »,
  /// « posé ét. 5 », « déjà posé ».
  String? _decalStatus(StepView view, DecalSheet? sheet) {
    final number = normalizeDecalNumber(_digits);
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
  List<Widget> markingList(StepView view) {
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
      if (view.decals.isNotEmpty) ...[const SizedBox(height: 8), ...rows(view)],
    ];
  }

  /// One line per decal (sheet, number, scheme), « ×2 » for several
  /// copies; touched: its marker's actions; « Retirer » takes one off.
  List<Widget> rows(StepView view) {
    final groups = <String, List<PlacedDecal>>{};
    for (final d in view.decals) {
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
          greyed: view.linkNote(group.first) != null,
          onTap: () => tapDecal(group.first),
          removeLabel: !_isOriginals(view, group.last)
              ? 'Retirer'
              : view.colours!.isHiddenDecal(group.last)
              ? 'Poser'
              : 'Ne pas poser',
          onRemove: () => _isOriginals(view, group.last)
              ? _toggleHidden(view, group.last)
              : _removeDecal(group.last),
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
    required this.removeLabel,
    required this.onRemove,
  });

  final String removeLabel;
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
        UnderlineButton(onPressed: onRemove, label: removeLabel),
      ],
    );
  }
}
