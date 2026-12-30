/// Decals at the workbench (brick 10c, docs/specs_decalques.md §4): the
/// « Décalques » block of a step and of the final marking, one box per
/// placement (touch: laid; long press: « Abîmé… »), and the damaged decal
/// dialog (replace, paint instead, ignore).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show DecalDamageOutcome, DecalSheet, DecalState;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_repository.dart';
import '../palette/palette_review.dart';
import '../palette/scheme.dart';
import '../palette/swatch_dialog.dart';
import '../placements/decal_keypad.dart';
import '../placements/decal_repository.dart';
import '../variants/variant_data.dart' show SwatchLabel, compareSwatches;

/// The decals of [stepId] shown at the workbench: those of [scheme] (the
/// active one) and those of all schemes, in printed order.
List<PlacedDecal> decalsOfStep(
  List<PlacedDecal> all,
  int stepId,
  String? scheme,
) => [
  for (final d in all)
    if (d.placement.stepId == stepId &&
        (scheme == null ||
            d.placement.scheme == null ||
            d.placement.scheme == scheme))
      d,
]..sort(_printedOrder);

int _printedOrder(PlacedDecal a, PlacedDecal b) {
  final bySheet = a.sheet.id.compareTo(b.sheet.id);
  if (bySheet != 0) return bySheet;
  final byNumber = compareDecalNumbers(a.number, b.number);
  return byNumber != 0 ? byNumber : a.id.compareTo(b.id);
}

/// A decal touched at the workbench: laid, or back to « à poser »; a
/// damaged one opens its dialog instead. A marker linked to a step does
/// nothing (it is laid with its step).
Future<void> toggleDecalAt(
  BuildContext context,
  WidgetRef ref,
  int kitId,
  PlacedDecal decal,
  String where,
  List<DecalSheet> sheets,
) async {
  if (decal.linked) return;
  if (decal.state == DecalState.damaged) {
    return markDecalDamaged(context, ref, kitId, decal, where, sheets);
  }
  await ref
      .read(decalRepositoryProvider)
      .setApplied(decal.id, decal.state != DecalState.applied);
}

/// « Abîmé… »: replace, paint instead, ignore, or not damaged after all.
Future<void> markDecalDamaged(
  BuildContext context,
  WidgetRef ref,
  int kitId,
  PlacedDecal decal,
  String where,
  List<DecalSheet> sheets,
) async {
  final repository = ref.read(decalRepositoryProvider);
  final choice = await showDamagedDialog(
    context,
    kitId: kitId,
    decal: decal,
    where: where,
    sheets: sheets,
  );
  switch (choice) {
    case null:
      return;
    case NotDamaged():
      await repository.setApplied(decal.id, false);
    case Damaged(
      :final outcome,
      :final sheetId,
      :final number,
      :final swatchIds,
    ):
      await repository.setDamaged(
        decal.id,
        outcome: outcome,
        replacementSheetId: sheetId,
        replacementNumber: number,
        swatchIds: swatchIds,
      );
  }
}

/// What became of a decal, as the block shows it: « à poser », « posé »,
/// « abîmé → Cartograf 7 », « abîmé → peint : XF-2, XF-61 », « abîmé →
/// ignoré », « abîmé ».
String decalStateText(
  PlacedDecal decal,
  List<DecalSheet> sheets,
  Map<int, SwatchReview> reviews,
) => switch ((decal.state, decal.outcome)) {
  (DecalState.todo, _) => 'à poser',
  (DecalState.applied, _) => 'posé',
  (DecalState.damaged, DecalDamageOutcome.replaced) =>
    switch (decal.replacedBy) {
      final r? => 'abîmé → ${sheetLabel(r.sheet, sheets)} ${r.number}',
      null => 'abîmé → remplacé',
    },
  (DecalState.damaged, DecalDamageOutcome.painted) =>
    'abîmé → peint : ${[for (final id in decal.swatchIds) reviews[id]?.swatch.manualCode ?? '?'].join(', ')}',
  (DecalState.damaged, DecalDamageOutcome.ignored) => 'abîmé → ignoré',
  (DecalState.damaged, null) => 'abîmé, à traiter',
};

/// « Décalques » of a step: varnish reminders, one row per decal and the
/// count of those done. [linkedNote] gives « posé ét. 5 » for a marker of
/// the final marking linked to a step (greyed, nothing to tick).
class DecalBlock extends StatelessWidget {
  const DecalBlock({
    super.key,
    required this.decals,
    required this.sheets,
    required this.reviews,
    required this.onToggle,
    required this.onDamaged,
    this.linkedNote,
    this.title = 'DÉCALQUES',
    this.varnish = true,
  });

  final List<PlacedDecal> decals;
  final List<DecalSheet> sheets;

  /// By colour of the original (`ResolvedScheme.byOriginal`).
  final Map<int, SwatchReview> reviews;
  final ValueChanged<PlacedDecal> onToggle;
  final ValueChanged<PlacedDecal> onDamaged;
  final String? Function(PlacedDecal)? linkedNote;

  /// Heading of the block: « DÉCALQUES », or the step in a session.
  final String title;

  /// Varnish reminders around the decals; a session shows them once.
  final bool varnish;

  @override
  Widget build(BuildContext context) {
    final own = [
      for (final d in decals)
        if (!d.linked) d,
    ];
    final done = own.where((d) => d.done).length;
    const muted = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text('$done / ${own.length} posés', style: muted),
            ],
          ),
        ),
        if (varnish && own.isNotEmpty)
          const _Varnish('Vernis brillant avant les décalques'),
        for (final d in decals)
          _DecalStateRow(
            decal: d,
            sheetName: sheetLabel(d.sheet, sheets),
            state: d.linked
                ? linkedNote?.call(d) ?? 'relié'
                : decalStateText(d, sheets, reviews),
            onTap: d.linked ? null : () => onToggle(d),
            onLongPress: d.linked ? null : () => onDamaged(d),
          ),
        if (own.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 4, top: 2, bottom: 6),
            child: Text('Toucher : posé. Appui long : abîmé…', style: muted),
          ),
          if (varnish) const _Varnish('Vernis mat après les décalques'),
        ],
      ],
    );
  }
}

/// A varnish reminder of the decal session (no box: nothing stored).
class _Varnish extends StatelessWidget {
  const _Varnish(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(
            Icons.water_drop_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecalStateRow extends StatelessWidget {
  const _DecalStateRow({
    required this.decal,
    required this.sheetName,
    required this.state,
    required this.onTap,
    required this.onLongPress,
  });

  final PlacedDecal decal;
  final String sheetName;
  final String state;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final damaged = decal.state == DecalState.damaged;
    final applied = decal.state == DecalState.applied;
    final greyed = decal.linked || decal.done;
    return Semantics(
      button: onTap != null,
      label: 'Décalque ${decal.number}, $sheetName, $state',
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('decal-row-${decal.id}'),
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: decal.linked
                    ? const Icon(Icons.link, color: AppColors.textSecondary)
                    : damaged
                    ? Icon(
                        Icons.close,
                        color: decal.done
                            ? AppColors.textSecondary
                            : AppColors.toCheckText,
                      )
                    : Checkbox(
                        value: applied,
                        onChanged: (_) => onTap?.call(),
                        // Green says "done"; the accent is for actions.
                        fillColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.inStockText
                              : Colors.transparent,
                        ),
                      ),
              ),
              DecalDiamond(number: decal.number, size: 32, greyed: greyed),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: sheetName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(
                        text: '  $state',
                        style: TextStyle(
                          fontSize: 13,
                          color: damaged && !decal.done
                              ? AppColors.toCheckText
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    color: greyed ? AppColors.textSecondary : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What Eric decided for a damaged decal.
sealed class DamageChoice {
  const DamageChoice();
}

/// Not damaged after all: back to « à poser ».
class NotDamaged extends DamageChoice {
  const NotDamaged();
}

/// Damaged, and what becomes of it (null: undecided).
class Damaged extends DamageChoice {
  const Damaged(
    this.outcome, {
    this.sheetId,
    this.number,
    this.swatchIds = const [],
  });

  final DecalDamageOutcome? outcome;
  final int? sheetId;
  final String? number;
  final List<int> swatchIds;
}

/// The « abîmé » dialog of a decal: « Remplacer par » (a sheet of the kit
/// and a number), « Peindre à la place » (palette colours, paint needs of
/// the kit, active scheme; « + Nouvelle couleur » adds one), « Ignorer ».
/// [where] says where it is laid (« étape 5 »).
Future<DamageChoice?> showDamagedDialog(
  BuildContext context, {
  required int kitId,
  required PlacedDecal decal,
  required String where,
  required List<DecalSheet> sheets,
}) {
  return showDialog<DamageChoice>(
    context: context,
    builder: (_) => _DamagedDialog(
      kitId: kitId,
      decal: decal,
      where: where,
      sheets: sheets,
    ),
  );
}

class _DamagedDialog extends ConsumerStatefulWidget {
  const _DamagedDialog({
    required this.kitId,
    required this.decal,
    required this.where,
    required this.sheets,
  });

  final int kitId;
  final PlacedDecal decal;
  final String where;
  final List<DecalSheet> sheets;

  @override
  ConsumerState<_DamagedDialog> createState() => _DamagedDialogState();
}

class _DamagedDialogState extends ConsumerState<_DamagedDialog> {
  /// Colours of the active scheme, read again when one is added: the
  /// original's (kept with the decal), as the variant paints them. Two that
  /// are painted the same show once.
  List<({int id, SwatchReview review})> get _palette {
    final scheme = ref.watch(resolvedSchemeProvider(widget.kitId));
    if (scheme == null) return const [];
    final byColour = <int, ({int id, SwatchReview review})>{};
    for (final MapEntry(key: id, value: review) in scheme.byOriginal.entries) {
      final own = scheme.all[id]!.swatch.scheme;
      if (own != null && own != scheme.scheme) continue;
      final shown = review.swatch.id;
      if (!byColour.containsKey(shown) || _swatchIds.contains(id)) {
        byColour[shown] = (id: id, review: review);
      }
    }
    return byColour.values.toList()
      ..sort((a, b) => compareSwatches(a.review.swatch, b.review.swatch));
  }

  /// Colours added here by « + Nouvelle couleur »: those not kept when the
  /// dialog closes go again.
  final Set<int> _created = {};

  /// « + Nouvelle couleur »: a colour added to the palette, ticked. Of the
  /// active scheme or of all: one of another scheme would not show here.
  Future<void> _newColour() async {
    final scheme = ref.read(resolvedSchemeProvider(widget.kitId))?.scheme;
    final edit = await showSwatchDialog(
      context,
      schemes: [?scheme],
      defaultScheme: null,
      otherSchemes: false,
    );
    if (edit == null || edit.code.trim().isEmpty || !mounted) return;
    final id = await ref
        .read(paletteRepositoryProvider)
        .addSwatch(
          kitId: widget.kitId,
          manualCode: edit.code,
          manualPaintId: edit.manualPaintId,
          scheme: edit.scheme,
          addedForDecal: true,
        );
    if (!mounted) return;
    setState(() {
      _created.add(id);
      _swatchIds.add(id);
    });
  }

  /// Closes with [result]; the colours added here and not kept go.
  Future<void> _close(DamageChoice? result) async {
    final kept =
        result is Damaged && result.outcome == DecalDamageOutcome.painted
        ? result.swatchIds.toSet()
        : const <int>{};
    final repository = ref.read(paletteRepositoryProvider);
    for (final id in _created.difference(kept)) {
      await repository.deleteSwatchById(id);
    }
    if (mounted) Navigator.pop(context, result);
  }

  late DecalDamageOutcome _outcome =
      widget.decal.outcome ?? DecalDamageOutcome.replaced;

  /// Sheet of the replacement: the one already chosen, else another sheet
  /// of the kit than the decal's, else the same one (a spare copy).
  late int? _sheetId =
      widget.decal.replacedBy?.sheet.id ??
      widget.sheets
          .where((s) => s.id != widget.decal.sheet.id)
          .firstOrNull
          ?.id ??
      widget.decal.sheet.id;
  late final _number = TextEditingController(
    text: widget.decal.replacedBy?.number ?? widget.decal.number,
  );
  late final Set<int> _swatchIds = {...widget.decal.swatchIds};

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  bool get _valid => switch (_outcome) {
    DecalDamageOutcome.replaced =>
      _sheetId != null && normalizeDecalNumber(_number.text).isNotEmpty,
    DecalDamageOutcome.painted => _swatchIds.isNotEmpty,
    DecalDamageOutcome.ignored => true,
  };

  String get _action => switch (_outcome) {
    DecalDamageOutcome.replaced => 'Remplacer',
    DecalDamageOutcome.painted =>
      _swatchIds.length > 1
          ? 'Peindre ces ${_swatchIds.length} couleurs'
          : 'Peindre cette couleur',
    DecalDamageOutcome.ignored => 'Ignorer ce décalque',
  };

  void _done() => _close(
    Damaged(
      _outcome,
      sheetId: _sheetId,
      number: _number.text,
      swatchIds: [
        for (final c in _palette)
          if (_swatchIds.contains(c.id)) c.id,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final decal = widget.decal;
    final dialog = AlertDialog(
      title: Row(
        children: [
          DecalDiamond(number: decal.number, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Décalque ${decal.number} abîmé'),
                Text(
                  '${sheetLabel(decal.sheet, widget.sheets)} · ${widget.where}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              FilterGroup(
                title: 'Que faire',
                child: FilterTabs<DecalDamageOutcome>(
                  options: const [
                    FilterOption(DecalDamageOutcome.replaced, 'Remplacer par'),
                    FilterOption(
                      DecalDamageOutcome.painted,
                      'Peindre à la place',
                    ),
                    FilterOption(DecalDamageOutcome.ignored, 'Ignorer'),
                  ],
                  selected: _outcome,
                  onSelected: (o) => setState(() => _outcome = o),
                ),
              ),
              const SizedBox(height: 16),
              ...switch (_outcome) {
                DecalDamageOutcome.replaced => _replace(),
                DecalDamageOutcome.painted => _paint(),
                DecalDamageOutcome.ignored => [
                  const Text(
                    'Le décalque ne sera pas posé ; il ne compte plus parmi '
                    'ceux qui restent.',
                  ),
                ],
              },
            ],
          ),
        ),
      ),
      actions: [
        if (decal.state == DecalState.damaged)
          UnderlineButton(
            label: 'Pas abîmé (à poser)',
            onPressed: () => _close(const NotDamaged()),
          ),
        UnderlineButton(label: 'Annuler', onPressed: () => _close(null)),
        SwatchButton(label: _action, onPressed: _valid ? _done : null),
      ],
    );
    // A tap outside or the system back closes like « Annuler ».
    return PopScope<DamageChoice>(
      canPop: _created.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(null);
      },
      child: dialog,
    );
  }

  List<Widget> _replace() => [
    FilterGroup(
      title: 'Planche',
      child: FilterTabs<int?>(
        options: [
          for (final s in widget.sheets)
            FilterOption(s.id, sheetLabel(s, widget.sheets)),
        ],
        selected: _sheetId,
        onSelected: (id) => setState(() => _sheetId = id),
      ),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: _number,
      maxLength: DecalKeypad.maxLength,
      decoration: const InputDecoration(
        labelText: 'Numéro du décalque de remplacement',
      ),
      onChanged: (_) => setState(() {}),
    ),
  ];

  List<Widget> _paint() {
    final chosen = [
      for (final c in _palette)
        if (_swatchIds.contains(c.id)) c.review,
    ];
    return [
      const Text(
        'Couleurs à peindre · palette de la maquette',
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      if (_palette.isEmpty)
        const Text(
          'La palette de la maquette est vide.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in _palette)
            _SwatchChoice(
              review: c.review,
              selected: _swatchIds.contains(c.id),
              onTap: () => setState(() {
                if (!_swatchIds.remove(c.id)) _swatchIds.add(c.id);
              }),
            ),
          UnderlineButton(label: '+ Nouvelle couleur', onPressed: _newColour),
        ],
      ),
      if (chosen.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Text('Pots', style: TextStyle(fontWeight: FontWeight.w600)),
        for (final r in chosen)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SwatchDot(number: r.swatch.label, color: r.color, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r.paint?.labelWithName ?? r.swatch.manualCode,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  switch (r.status) {
                    SwatchStatus.inStock => 'en stock',
                    SwatchStatus.equivalent => 'équivalent en stock',
                    SwatchStatus.myChoice => 'mon choix, en stock',
                    SwatchStatus.missing =>
                      r.paint == null ? 'à lier' : 'manquant → achats',
                  },
                  style: TextStyle(
                    fontSize: 13,
                    color: r.status == SwatchStatus.missing
                        ? AppColors.missingText
                        : AppColors.inStockText,
                  ),
                ),
              ],
            ),
          ),
      ],
      const SizedBox(height: 12),
      const Text(
        'Se peint dans la séance décalques, après le vernis brillant. Si tu '
        'choisis ensuite « Remplacer par » ou « Ignorer », ces couleurs ne '
        'sont plus rattachées au décalque ; une couleur ajoutée ici et qui ne '
        'sert nulle part ailleurs quitte la palette (et les achats).',
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
    ];
  }
}

/// A palette colour to tick: numbered dot and manual code, ink frame when
/// chosen.
class _SwatchChoice extends StatelessWidget {
  const _SwatchChoice({
    required this.review,
    required this.selected,
    required this.onTap,
  });

  final SwatchReview review;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Couleur ${review.swatch.label}, ${review.swatch.manualCode}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          side: BorderSide(
            color: selected ? AppColors.text : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwatchDot(
                  number: review.swatch.label,
                  color: review.color,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  review.swatch.manualCode,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.check, size: 16),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
