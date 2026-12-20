part of 'placement_screen.dart';

/// The "Décal" tool of the guided entry (brick 10b, lot 14): sheet, scheme
/// and number pad, laying a decal on its printed marker (linked to a step
/// on a marking page), the actions of a decal touched, the decals of the
/// step's list and the marking's count. Mixed into the screen's state.
mixin _DecalTool on ConsumerState<PlacementScreen> {
  /// Sheet, scheme (null: all) and number of the "Décal" tool; the sheet and
  /// scheme stay chosen from step to step.
  int? _sheetId;
  String? _decalScheme;
  String _decalDigits = '';

  /// Decal placement waiting for its new point after "Déplacer".
  PlacedDecal? _movingDecal;

  /// What the screen shows of the current step.
  _StepView? get _view;

  void _snack(String text, {VoidCallback? onUndo});

  /// Nothing waits for a new point any more.
  void _stopMoving();

  DecalRepository get _decals => ref.read(decalRepositoryProvider);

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
