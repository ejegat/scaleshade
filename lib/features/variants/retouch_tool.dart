/// Tool « Peinture » of the guided entry in a variant (brick 9): a placed
/// part touched, its colours in the variant are changed, or put back to the
/// matching. Nothing is placed nor moved: that belongs to the original.
///
/// Brick 9b: a part whose colour becomes several is shared out in the
/// panel, one touch per part; the guided pass ([guided]) goes from one to
/// the next, whatever the step.
library;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ColourMark;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../placements/colour_selector_dialog.dart';
import '../placements/placement_repository.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../placements/placement_tool.dart';
import '../placements/step_view.dart';
import '../../core/utils/paint_name.dart';
import 'sharing.dart';
import 'target_dialog.dart';
import 'variant_data.dart';
import 'variant_repository.dart';

/// Name shown under the code of a colour; null when it says nothing more.
String? shownPaintName(SwatchReview review) {
  final paint = review.paint;
  if (paint == null) return null;
  final name = paintNameAfterCode(review.swatch.manualCode, paint.paint.name);
  return name.isEmpty ? null : name;
}

class RetouchTool extends PlacementTool {
  RetouchTool(super.host, this.scheme, {this.guided = false});

  final SchemeKey scheme;

  /// The guided pass: once a part is shared out, on to the next one.
  bool guided;

  /// The part or mark being shared out, or checked.
  ShareItem? _current;

  /// Colours ticked for it, when it takes several (« Plusieurs couleurs »).
  bool _several = false;
  Set<int> _picked = const {};

  VariantRepository get _repo => ref.read(variantRepositoryProvider);
  int get _variantId => scheme.variantId!;
  SchemeColours? get _colours => ref.read(schemeProvider(scheme))?.colours;

  /// Drawn in orange on the page.
  int? get currentPlacementId => switch (_current) {
    SharedPart(:final placed) => placed.placement.id,
    _ => null,
  };
  int? get currentMarkId => switch (_current) {
    SharedMark(:final mark) => mark.id,
    _ => null,
  };

  /// Colours the current part can take, for the pens of the notes.
  List<int> penColours(StepView view) => switch (_current) {
    final item? => [
      for (final id in _choices(item, view.colours!).expand((c) => c.targets))
        ?view.looks[id]?.color,
    ],
    null => const [],
  };

  @override
  String get label => 'Peinture';

  @override
  String hint(StepView view) => switch (_current) {
    SharedPart(:final placed) =>
      'Choisissez à droite la couleur de ${placed.partLabel}, ou touchez une '
          'autre pièce.',
    SharedMark() => 'Choisissez à droite la couleur de ce repère.',
    null =>
      'Touchez une pièce pour changer ses couleurs dans cette variante, même '
          'si l’original la monte sans peinture.',
  };

  @override
  Future<void> tapPage(StepView view, Offset point) async =>
      snack('Une variante ne pose pas de pièce : touchez-en une déjà posée.');

  @override
  void clearTyped() => _select(null);

  // --- Sharing out ----------------------------------------------------------

  void _select(ShareItem? item) {
    _current = item;
    _several = false;
    _picked = const {};
    final colours = _colours;
    if (item == null || colours == null) return;
    // What was chosen already, when it is shared out again.
    final chosen = switch (item) {
      SharedPart(:final placed) => switch (colours.data?.overrideOf(
        placed.placement.id,
      )) {
        null => const <int>{},
        final own => {
          for (final c in colours.data!.coloursOf(own))
            shownColourId(colourId: c.colourId, swatchId: c.swatchId),
        },
      },
      SharedMark(:final mark) => {
        for (final t in colours.data?.markTargets ?? const [])
          if (t.markId == mark.id)
            shownColourId(colourId: t.colourId, swatchId: t.swatchId),
      },
    };
    final choices = _choices(item, colours);
    _picked = {
      for (final c in choices)
        for (final id in c.targets)
          if (chosen.contains(id)) id,
    };
    _several =
        choices.length > 1 ||
        choices.any((c) => c.targets.where(_picked.contains).length > 1);
  }

  /// The colours of [item] that become several, with what they become.
  List<({int swatchId, List<int> targets})> _choices(
    ShareItem item,
    SchemeColours colours,
  ) => [
    for (final id in item.swatchIds.toSet())
      if (colours.isSplit(id)) (swatchId: id, targets: colours.targetsOf(id)),
  ];

  /// Everything the guided pass goes through: to share out, then to check.
  List<ShareItem> _queue() {
    final sharing = ref.read(sharingProvider(scheme));
    return [...?sharing?.toShare, ...?sharing?.toCheck];
  }

  /// The one after [item] in the pass, the first one after the last.
  ShareItem? _after(ShareItem? item) {
    final queue = _queue();
    final index = item == null ? -1 : queue.indexOf(item);
    final others = [...queue.skip(index + 1), ...queue.take(index + 1)];
    return others.where((i) => i != item).firstOrNull;
  }

  void _show(ShareItem? item) {
    if (item != null) host.showStep(item.stepId, item.pageId);
    update(() => _select(item));
  }

  /// « Pièce suivante à répartir ».
  void next() {
    guided = true;
    _show(_after(_current) ?? _current ?? _queue().firstOrNull);
  }

  /// Makes a change to [item], then goes on.
  Future<void> _apply(
    ShareItem item,
    String text,
    Future<VariantSnapshot> Function() change,
  ) async {
    final following = guided ? _after(item) : null;
    final before = await change();
    if (!mounted) return;
    _show(following);
    snack(
      text,
      onUndo: () async {
        await _repo.restore(before);
        if (mounted) _show(item);
      },
    );
  }

  String _name(ShareItem item) => switch (item) {
    SharedPart(:final placed) => placed.partLabel,
    SharedMark() => 'Repère',
  };

  Future<void> _share(StepView view, ShareItem item, Set<int> chosen) {
    final names = frenchList([
      for (final id in chosen) view.looks[id]?.number ?? '?',
    ]);
    return _apply(
      item,
      '${_name(item)} : $names',
      () => switch (item) {
        SharedPart(:final placed) => _repo.share(
          _variantId,
          placed.placement.id,
          chosen,
        ),
        SharedMark(:final mark) => _repo.shareMark(
          _variantId,
          mark.id,
          chosen.single,
        ),
      },
    );
  }

  /// Main action of the panel, under it; null for « Étape suivante ».
  ({String label, VoidCallback? onPressed})? action(StepView view) {
    final item = _current;
    if (item != null && _several) {
      final complete = _choices(
        item,
        view.colours!,
      ).every((c) => c.targets.any(_picked.contains));
      return (
        label: 'Valider ces couleurs',
        onPressed: complete ? () => _share(view, item, _picked) : null,
      );
    }
    final left = ref.watch(sharingProvider(scheme))?.toShare.length ?? 0;
    final check = ref.watch(sharingProvider(scheme))?.toCheck.length ?? 0;
    if (!guided || left + check == 0) return null;
    return (
      label: left > 0
          ? 'Pièce suivante à répartir'
          : 'Pièce suivante à vérifier',
      onPressed: left + check == 1 && item != null ? null : next,
    );
  }

  void tapMark(ColourMark mark) {
    final colours = _colours;
    final placed = ref.read(placedPartsProvider(scheme.kitId)).value;
    final original = ref
        .read(colourMarksProvider(scheme.kitId))
        .value
        ?.where((m) => m.id == mark.id)
        .firstOrNull;
    if (colours != null &&
        placed != null &&
        original != null &&
        colours.isLooseMark(original, placed)) {
      return update(() => _select(SharedMark(original)));
    }
    snack(
      original != null && (colours?.isSplit(original.swatchId) ?? false)
          ? 'Ce repère suit les pièces de l’étape qui ont sa couleur.'
          : 'Un repère de couleur suit la correspondance de la variante.',
    );
  }

  /// A placed part touched: shared out in the panel when one of its colours
  /// becomes several, checked there when the original changed, else its
  /// colours are changed freely.
  Future<void> tapPart(PlacedPart shown) async {
    final colours = _colours;
    final original = _originalOf(shown.placement.id);
    if (colours == null || original == null) return;
    final item = SharedPart(original);
    final split = _choices(item, colours).isNotEmpty;
    if ((split && !shown.retouched) || shown.toCheck) {
      return update(() => _select(item));
    }
    update(() => _select(null));
    return edit(shown);
  }

  PlacedPart? _originalOf(int placementId) => ref
      .read(placedPartsProvider(scheme.kitId))
      .value
      ?.where((p) => p.placement.id == placementId)
      .firstOrNull;

  // --- Touching up ----------------------------------------------------------

  /// Colours of a placed part in the variant, any of the palette.
  Future<void> edit(PlacedPart placed) async {
    final view = this.view;
    if (view == null) return;
    final id = placed.placement.id;
    final item = _current;
    final current = {
      // None is chosen yet when it is to share out.
      if (!placed.toShare)
        for (final c in placed.colours) c.swatchId,
    };
    final timing = {
      for (final c in placed.colours)
        c.swatchId: view.afterStep(c.paintAfterStepId),
    };
    final result = await showColourSelector(
      context,
      partLabel: placed.partLabel,
      stepNumber: view.step.step.number,
      steps: view.paintSteps,
      paintAfter: timing,
      swatches: view.swatches,
      looks: view.looks,
      paintNames: view.paintNames,
      selected: current,
      retouched: placed.retouched,
      onNewColour: _newColour,
    );
    Future<void> apply(
      String text,
      Future<VariantSnapshot> Function() change,
    ) async {
      if (item != null) return _apply(item, text, change);
      final before = await change();
      if (!mounted) return;
      snack(text, onUndo: () => _repo.restore(before));
    }

    switch (result) {
      case ColoursChosen(:final swatchIds, :final paintAfter):
        final same =
            setEquals(swatchIds, current) &&
            swatchIds.every((s) => paintAfter[s] == timing[s]);
        if (same && !placed.toCheck && !placed.toShare) {
          return _repo.deleteUnusedColours(_variantId);
        }
        await apply(
          '${placed.partLabel} retouchée',
          () =>
              _repo.retouch(_variantId, id, swatchIds, paintAfter: paintAfter),
        );
      case PlacedActionChosen(action: PlacedAction.reset):
        await _reset(placed, apply);
      case PlacedActionChosen() || null:
        // A colour added, then nothing chosen: it goes.
        await _repo.deleteUnusedColours(_variantId);
    }
  }

  Future<void> _reset(
    PlacedPart placed,
    Future<void> Function(String, Future<VariantSnapshot> Function()) apply,
  ) => apply(
    '${placed.partLabel} suit à nouveau la correspondance',
    () => _repo.resetPlacement(_variantId, placed.placement.id),
  );

  Future<NewColour?> _newColour() async {
    final choice = await showTargetDialog(context);
    if (choice is! ColourTarget) return null;
    final id = await _repo.addColour(_variantId, choice.asked);
    final data = (await _repo.variantsOf(scheme.kitId))
        .firstWhere((v) => v.id == _variantId);
    final swatch = SchemeColours(
      swatches: const [],
      data: data,
    ).swatches.firstWhere((s) => s.id == id);
    final review = ref.read(reviewerProvider)(swatch);
    return (
      swatch: swatch,
      look: (number: swatch.label, color: review.color),
      name: shownPaintName(review),
    );
  }

  // --------------------------------------------------------------------------

  static const _muted = TextStyle(fontSize: 14, color: AppColors.textSecondary);

  /// What is being shared out, else what is left and the colours of the
  /// variant.
  @override
  Widget panel(StepView view) {
    final item = _current;
    if (item != null && item.stepId == view.step.step.id) {
      return _itemPanel(view, item);
    }
    final reviews = ref.watch(schemeProvider(scheme))?.reviews ?? const [];
    final sharing = ref.watch(sharingProvider(scheme));
    final left = sharing?.toShare.length ?? 0;
    final check = sharing?.toCheck.length ?? 0;
    final data = view.colours?.data;
    final retouched = [
      for (final p in data?.placements ?? const [])
        if (view.colours!.isRetouched(p.placementId)) p,
    ].length;
    final split =
        data?.targets.any((t) => view.colours!.isSplit(t.swatchId)) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (left > 0)
          Text(
            '${plural(left, 'pièce')} à répartir dans la maquette.',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.toCheckText,
            ),
          )
        else if (split)
          const Text('Tout est réparti.', style: _muted),
        if (check > 0)
          Text(
            '${plural(check, 'pièce')} à vérifier : l’original a changé.',
            style: const TextStyle(fontSize: 14, color: AppColors.toCheckText),
          ),
        if (left + check > 0 && !guided)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: UnderlineButton(
              label: left > 0 ? 'Répartir pièce par pièce' : 'Les vérifier',
              onPressed: next,
            ),
          ),
        Text(
          retouched == 0
              ? 'Aucune pièce retouchée.'
              : '${plural(retouched, 'pièce')} retouchée${retouched > 1 ? 's' : ''} '
                    'dans la maquette.',
          style: _muted,
        ),
        const SizedBox(height: NuancierMetrics.gapM),
        for (final r in reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
            child: Row(
              children: [
                SwatchDot(number: r.swatch.label, color: r.color, size: 28),
                const SizedBox(width: NuancierMetrics.gapS),
                Expanded(
                  child: Text(
                    [r.swatch.manualCode, ?shownPaintName(r)].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _itemPanel(StepView view, ShareItem item) {
    final colours = view.colours!;
    final all = ref.watch(schemeProvider(scheme))?.all ?? const {};
    final choices = _choices(item, colours);
    final placed = item is SharedPart ? item.placed : null;
    final shown = placed == null
        ? null
        : view.parts
              .where((p) => p.placement.id == placed.placement.id)
              .firstOrNull;
    String code(int id) => all[id]?.swatch.manualCode ?? '?';

    void touch(int id) {
      if (!_several) {
        _share(view, item, {id});
        return;
      }
      update(
        () => _picked = _picked.contains(id)
            ? ({..._picked}..remove(id))
            : {..._picked, id},
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          placed == null ? 'Repère sans pièce' : 'Pièce ${placed.partLabel}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (shown?.toCheck ?? false)
          Padding(
            padding: const EdgeInsets.only(top: NuancierMetrics.gapXs),
            child: Text(
              'À vérifier : l’original a changé. Il donne maintenant '
              '${placed!.colours.isEmpty ? 'aucune couleur' : frenchList([for (final c in placed.colours) code(c.swatchId)])}.',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.toCheckText,
              ),
            ),
          ),
        for (final choice in choices) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: NuancierMetrics.gapS),
            child: Text(
              '${code(choice.swatchId)} devient, '
              '${_several ? 'une ou plusieurs :' : 'pour cette ${placed == null ? 'marque' : 'pièce'} :'}',
              style: _muted,
            ),
          ),
          for (final id in choice.targets)
            NuancierTile(
              selected: _picked.contains(id),
              onTap: () => touch(id),
              child: Padding(
                padding: const EdgeInsets.all(NuancierMetrics.gapM),
                child: Row(
                  children: [
                    SwatchDot(
                      number: view.looks[id]?.number ?? '?',
                      color: view.looks[id]?.color,
                      size: 40,
                    ),
                    const SizedBox(width: NuancierMetrics.gapM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            code(id),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (all[id] case final r?)
                            if (shownPaintName(r) case final name?)
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _muted,
                              ),
                        ],
                      ),
                    ),
                    if (_several && _picked.contains(id))
                      const Icon(Icons.check, color: AppColors.text),
                  ],
                ),
              ),
            ),
        ],
        Wrap(
          spacing: NuancierMetrics.gapS,
          children: [
            if (placed != null && choices.length == 1)
              UnderlineButton(
                label: _several ? 'Une seule couleur' : 'Plusieurs couleurs',
                onPressed: () => update(() {
                  _several = !_several;
                  if (!_several && _picked.length > 1) _picked = const {};
                }),
              ),
            if (shown != null) ...[
              if (shown.toCheck && choices.isEmpty || shown.retouched)
                UnderlineButton(
                  label: 'Garder',
                  onPressed: () => _apply(
                    item,
                    '${shown.partLabel} gardée',
                    () => _repo.keepOwn(_variantId, shown.placement.id),
                  ),
                ),
              UnderlineButton(
                label: 'Autres couleurs…',
                onPressed: () => edit(shown),
              ),
              if (!shown.toShare)
                UnderlineButton(
                  label: 'Rétablir',
                  onPressed: () => _reset(
                    shown,
                    (text, change) => _apply(item, text, change),
                  ),
                ),
            ],
          ],
        ),
      ],
    );
  }
}
