/// Decals at the workbench (brick 10c, docs/specs_decalques.md §4): the
/// « Décalques » block of a step and of the final marking, one box per
/// placement (touch: laid; long press: « Abîmé… »), and the damaged decal
/// dialog (replace, paint instead, ignore).
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show DecalDamageOutcome, DecalSheet, DecalState;
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../palette/palette_review.dart';
import '../placements/decal_keypad.dart';
import '../placements/decal_repository.dart';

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
  });

  final List<PlacedDecal> decals;
  final List<DecalSheet> sheets;
  final Map<int, SwatchReview> reviews;
  final ValueChanged<PlacedDecal> onToggle;
  final ValueChanged<PlacedDecal> onDamaged;
  final String? Function(PlacedDecal)? linkedNote;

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
              const Expanded(
                child: Text(
                  'DÉCALQUES',
                  style: TextStyle(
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
        if (own.isNotEmpty)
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
          const _Varnish('Vernis mat après les décalques'),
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
/// the kit), « Ignorer ». [where] says where it is laid (« étape 5 »).
Future<DamageChoice?> showDamagedDialog(
  BuildContext context, {
  required PlacedDecal decal,
  required String where,
  required List<DecalSheet> sheets,
  required List<SwatchReview> palette,
}) {
  return showDialog<DamageChoice>(
    context: context,
    builder: (_) => _DamagedDialog(
      decal: decal,
      where: where,
      sheets: sheets,
      palette: palette,
    ),
  );
}

class _DamagedDialog extends StatefulWidget {
  const _DamagedDialog({
    required this.decal,
    required this.where,
    required this.sheets,
    required this.palette,
  });

  final PlacedDecal decal;
  final String where;
  final List<DecalSheet> sheets;
  final List<SwatchReview> palette;

  @override
  State<_DamagedDialog> createState() => _DamagedDialogState();
}

class _DamagedDialogState extends State<_DamagedDialog> {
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

  void _done() => Navigator.pop(
    context,
    Damaged(
      _outcome,
      sheetId: _sheetId,
      number: _number.text,
      swatchIds: [
        for (final r in widget.palette)
          if (_swatchIds.contains(r.swatch.id)) r.swatch.id,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final decal = widget.decal;
    return AlertDialog(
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
            onPressed: () => Navigator.pop(context, const NotDamaged()),
          ),
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(label: _action, onPressed: _valid ? _done : null),
      ],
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
      for (final r in widget.palette)
        if (_swatchIds.contains(r.swatch.id)) r,
    ];
    return [
      const Text(
        'Couleurs à peindre · palette de la maquette',
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      if (widget.palette.isEmpty)
        const Text(
          'La palette de la maquette est vide.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final r in widget.palette)
            _SwatchChoice(
              review: r,
              selected: _swatchIds.contains(r.swatch.id),
              onTap: () => setState(() {
                if (!_swatchIds.remove(r.swatch.id)) {
                  _swatchIds.add(r.swatch.id);
                }
              }),
            ),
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
                SwatchDot(number: r.swatch.number, color: r.color, size: 24),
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
        'sont plus rattachées au décalque.',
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
      label: 'Couleur ${review.swatch.number}, ${review.swatch.manualCode}',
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
                  number: review.swatch.number,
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
