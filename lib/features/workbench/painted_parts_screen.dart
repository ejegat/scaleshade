import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/status_tag.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../../core/database/app_database.dart' show PaletteSwatch;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/swatch_dot.dart';
import '../kits/kit_repository.dart';
import '../palette/palette_review.dart';
import '../placements/placement_repository.dart';
import '../steps/step_repository.dart';
import 'painted_parts.dart';
import 'planning_view.dart';
import 'step_screen.dart';
import 'workbench_providers.dart';

enum _View { planning, bySprue, byColour, list }

/// Screen 8: the planning (assembly tree, ergonomics lot 8), and painted
/// parts by sprue, by colour or as a list, with a colour filter to paint
/// one colour across all steps in one session.
///
/// Opened from a step screen, it pops with the id of a step to open
/// instead (« Ouvrir l'étape N »), or nothing.
class PaintedPartsScreen extends ConsumerStatefulWidget {
  const PaintedPartsScreen({
    super.key,
    required this.kitId,
    this.fromStep = false,
    this.stepId,
  });

  final int kitId;

  /// Opened from a step screen: the bottom button goes back to it.
  final bool fromStep;

  /// The step chosen at first in the planning; null for the one in
  /// progress.
  final int? stepId;

  @override
  ConsumerState<PaintedPartsScreen> createState() => _PaintedPartsScreenState();
}

class _PaintedPartsScreenState extends ConsumerState<PaintedPartsScreen> {
  _View _view = _View.planning;

  /// « Ouvrir l'étape N » from the planning: back to the step screen with
  /// it, or open it with the arrival question.
  void _openStep(int stepId) {
    if (widget.fromStep) {
      Navigator.pop(context, stepId);
    } else {
      openStep(context, ref, widget.kitId, stepId);
    }
  }

  int? _swatchId;

  @override
  Widget build(BuildContext context) {
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final progress = ref.watch(kitProgressProvider(widget.kitId));
    final reviews = ref.watch(swatchReviewsProvider(widget.kitId));
    final placements =
        ref.watch(placementsProvider(widget.kitId)).value ?? const [];
    final sprues = ref.watch(spruesProvider(widget.kitId)).value ?? const [];
    final inUse = [for (final c in progress.perSwatch) c.swatch];
    if (!inUse.any((s) => s.id == _swatchId)) _swatchId = null;

    final data = PaintedParts(
      progress: progress,
      placements: placements,
      sprues: sprues,
      declared: ref.watch(partsProvider(widget.kitId)).value ?? const [],
      swatches: inUse,
      swatchId: _swatchId,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(kit?.name ?? ''),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                child: _view == _View.planning
                    ? PlanningView(
                        kitId: widget.kitId,
                        initialStepId: widget.stepId,
                        onOpenStep: _openStep,
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: placements.isEmpty && sprues.isEmpty
                                ? const _Empty()
                                : switch (_view) {
                                    _View.planning ||
                                    _View.bySprue => _CardsView(
                                      children: [
                                        for (final g in data.bySprue)
                                          _GroupCard(
                                            title: Text(g.title),
                                            count: g.toPaint == 0
                                                ? 'aucune couleur posée'
                                                : '${g.painted} sur ${g.toPaint} '
                                                      'peintes',
                                            parts: g.parts,
                                            data: data,
                                            reviews: reviews,
                                          ),
                                      ],
                                    ),
                                    _View.byColour => _CardsView(
                                      children: [
                                        for (final c in data.byColour)
                                          _GroupCard(
                                            title: Row(
                                              children: [
                                                SwatchDot(
                                                  number: c.swatch.number,
                                                  color: reviews[c.swatch.id]
                                                      ?.color,
                                                ),
                                                const SizedBox(width: 10),
                                                Flexible(
                                                  child: Text(
                                                    _colourTitle(
                                                      c.swatch.manualCode,
                                                      reviews[c.swatch.id],
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            count:
                                                '${c.painted} sur ${c.parts.length} '
                                                'peintes',
                                            parts: c.parts,
                                            data: data,
                                            reviews: reviews,
                                          ),
                                      ],
                                    ),
                                    _View.list => _PartsTable(
                                      data: data,
                                      reviews: reviews,
                                    ),
                                  },
                          ),
                          const SizedBox(width: 24),
                          SizedBox(
                            width: 300,
                            child: _sidePanel(inUse, reviews, progress.current),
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

  static String _colourTitle(String code, SwatchReview? review) {
    final paint = review?.paint;
    return paint == null ? code : '$code · ${paint.paint.name}';
  }

  Widget _header(String kitName) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Retour',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kitName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Text(
                  'Pièces peintes',
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          FilterTabs<_View>(
            options: const [
              FilterOption(_View.planning, 'Planning'),
              FilterOption(_View.bySprue, 'Par grappe'),
              FilterOption(_View.byColour, 'Par couleur'),
              FilterOption(_View.list, 'Liste'),
            ],
            selected: _view,
            onSelected: (v) => setState(() => _view = v),
          ),
        ],
      ),
    );
  }

  Widget _sidePanel(
    List<PaletteSwatch> inUse,
    Map<int, SwatchReview> reviews,
    StepWithZones? current,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  Text(
                    'Légende',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  for (final state in PartState.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          _PartChip.sample(state),
                          const SizedBox(width: 12),
                          Expanded(child: Text(_legend(state))),
                        ],
                      ),
                    ),
                  const Row(
                    children: [
                      _ColourMark(color: 0xFF5B5A36, painted: true),
                      SizedBox(width: 3),
                      _ColourMark(color: 0xFF5B5A36, painted: false),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Pièce à plusieurs couleurs : point plein = '
                          'peinte, cercle vide = à peindre',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    'Filtrer par couleur',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  if (inUse.isEmpty)
                    const Text(
                      'Aucune couleur posée pour l’instant.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in inUse)
                        Semantics(
                          button: true,
                          selected: s.id == _swatchId,
                          label: 'Couleur ${s.number}, ${s.manualCode}',
                          child: Tooltip(
                            message: s.manualCode,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => setState(
                                () =>
                                    _swatchId = s.id == _swatchId ? null : s.id,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: s.id == _swatchId
                                        ? AppColors.text
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                ),
                                child: SwatchDot(
                                  number: s.number,
                                  color: reviews[s.id]?.color,
                                  size: 38,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _swatchId == null
                        ? 'Un filtre ne garde que les pièces d’une couleur, '
                              'toutes étapes confondues, pour les peindre en '
                              'une session.'
                        : 'Filtre actif : touchez à nouveau la couleur pour '
                              'tout revoir.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Touchez une pièce pour cocher ses couleurs peintes.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (current != null) ...[
              const SizedBox(height: 12),
              SwatchButton(
                onPressed: () => widget.fromStep
                    ? Navigator.pop(context)
                    : openStep(context, ref, widget.kitId, current.step.id),
                label: widget.fromStep
                    ? 'Retour à l’étape'
                    : 'Ouvrir l’étape ${current.step.number}',
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _legend(PartState state) => switch (state) {
    PartState.painted => 'Peinte',
    PartState.blocking => 'Bloquante pour l’étape en cours',
    PartState.partial => 'Partielle (couleurs)',
    PartState.later => 'À peindre plus tard',
    PartState.afterStep => 'Après montage (étape à terminer)',
    PartState.none => 'Sans couleur posée',
  };
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aucune pièce pour l’instant. Déclarez les grappes de la boîte et '
            'posez les pastilles sur la notice (onglet « 4 Pastilles ») : '
            'les pièces apparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Cards on two columns when the width allows, filled alternately.
class _CardsView extends StatelessWidget {
  const _CardsView({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const Card(
        child: Center(
          child: Text(
            'Aucune pièce de cette couleur.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 760 ? 2 : 1;
        return SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = c; i < children.length; i += columns)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: children[i],
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.title,
    required this.count,
    required this.parts,
    required this.data,
    required this.reviews,
  });

  final Widget title;
  final String count;
  final List<PartProgress> parts;
  final PaintedParts data;
  final Map<int, SwatchReview> reviews;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.headlineSmall,
                    child: title,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  count,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final part in parts)
                  _PartChip(
                    part: part,
                    reviews: reviews,
                    blockingStep: data.progress.current?.step.number,
                    onTap: part.placements.isEmpty
                        ? null
                        : () => showPartColours(context, part, data, reviews),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A part with its state: colour, label and, for painted parts, a check
/// mark (the state never relies on colour alone).
class _PartChip extends StatelessWidget {
  const _PartChip({
    required this.part,
    required this.reviews,
    this.blockingStep,
    this.onTap,
  }) : sampleState = null;

  const _PartChip.sample(PartState state)
    : part = null,
      reviews = const {},
      blockingStep = null,
      onTap = null,
      sampleState = state;

  final PartProgress? part;

  /// Colour of each swatch, for the small dots of a multi-colour part.
  final Map<int, SwatchReview> reviews;
  final int? blockingStep;
  final VoidCallback? onTap;
  final PartState? sampleState;

  static (Color, Color) colorsOf(PartState state) => switch (state) {
    PartState.painted => (AppColors.inStock, AppColors.inStockText),
    PartState.blocking => (AppColors.missing, AppColors.missingText),
    PartState.partial => (AppColors.partial, AppColors.partialText),
    PartState.later ||
    PartState.afterStep => (const Color(0xFFEFECE6), const Color(0xFF3A3F44)),
    PartState.none => (AppColors.surface, AppColors.textSecondary),
  };

  String get _label {
    final p = part!;
    return switch (p.state) {
      PartState.painted => p.reference,
      PartState.blocking => '${p.reference} · étape $blockingStep',
      PartState.partial => '${p.reference} · ${p.painted}/${p.total}',
      PartState.afterStep => '${p.reference} · après ét. ${p.waitingFor}',
      PartState.later || PartState.none => p.reference,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = sampleState ?? part!.state;
    final (background, foreground) = colorsOf(state);
    final box = Container(
      constraints: sampleState == null
          ? const BoxConstraints(minHeight: 40, minWidth: 48)
          : null,
      width: sampleState == null ? null : 40,
      height: sampleState == null ? null : 24,
      padding: sampleState == null
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
          : null,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        border: state == PartState.none
            ? Border.all(color: AppColors.borderLight)
            : null,
      ),
      child: sampleState != null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        state == PartState.none || state == PartState.later
                        ? FontWeight.w400
                        : FontWeight.w500,
                    color: foreground,
                  ),
                ),
                if (state == PartState.painted) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.check, size: 16, color: foreground),
                ],
                if (state == PartState.afterStep) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.call_merge, size: 16, color: foreground),
                ],
                // Several colours: one small dot each, full when painted,
                // hollow when still to paint.
                if (part!.total > 1) ...[
                  const SizedBox(width: 6),
                  for (final p in part!.placements)
                    Padding(
                      padding: const EdgeInsets.only(left: 3),
                      child: _ColourMark(
                        color: reviews[p.swatchId]?.color,
                        painted: p.isPainted,
                      ),
                    ),
                ],
              ],
            ),
    );
    if (part == null) return box;
    return Semantics(
      button: onTap != null,
      label: '${part!.reference}, ${_PaintedPartsScreenState._legend(state)}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          onTap: onTap,
          child: box,
        ),
      ),
    );
  }
}

/// List view: one row per placed part.
class _PartsTable extends StatelessWidget {
  const _PartsTable({required this.data, required this.reviews});

  final PaintedParts data;
  final Map<int, SwatchReview> reviews;

  @override
  Widget build(BuildContext context) {
    final parts = data.parts;
    return ListTable(
      columns: const [
        TableColumn('Pièce', width: 100),
        TableColumn('Couleurs'),
        TableColumn('Étapes', width: 140),
        TableColumn('État', width: 240),
      ],
      rowCount: parts.length,
      onRowTap: (i) => showPartColours(context, parts[i], data, reviews),
      footer: TableHint(
        parts.isEmpty
            ? 'Aucune pièce avec une couleur posée.'
            : 'Touchez une ligne pour cocher les couleurs peintes de la pièce.',
      ),
      cellsOf: (i) {
        final part = parts[i];
        final steps = data.stepsOf(part);
        return [
          Text(
            part.reference,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final p in part.placements) ...[
                  if (reviews[p.swatchId] case final r?) ...[
                    SwatchDot(
                      number: r.swatch.number,
                      color: r.color,
                      size: 26,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      r.swatch.manualCode,
                      style: TextStyle(
                        decoration: p.isPainted
                            ? TextDecoration.lineThrough
                            : null,
                        color: p.isPainted
                            ? AppColors.textSecondary
                            : AppColors.text,
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                ],
              ],
            ),
          ),
          Text(
            steps.length == 1
                ? 'étape ${steps.single}'
                : 'étapes ${steps.join(', ')}',
            overflow: TextOverflow.ellipsis,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusTag.custom(
              label: _PaintedPartsScreenState._legend(part.state),
              color: _PartChip.colorsOf(part.state).$2,
              icon: switch (part.state) {
                PartState.painted => Icons.check,
                PartState.blocking => Icons.priority_high,
                PartState.partial => Icons.timelapse,
                PartState.later => Icons.schedule,
                PartState.afterStep => Icons.call_merge,
                PartState.none => Icons.remove,
              },
            ),
          ),
        ];
      },
    );
  }
}

/// The colours placed on a part, each with its "painted" box.
Future<void> showPartColours(
  BuildContext context,
  PartProgress part,
  PaintedParts data,
  Map<int, SwatchReview> reviews,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => _PartColoursDialog(
      reference: part.reference,
      colourIds: [for (final p in part.placements) p.id],
      reviews: reviews,
      kitId: data.progress.steps.firstOrNull?.step.kitId,
      stepNumber: data.progress.numberOf,
    ),
  );
}

class _PartColoursDialog extends ConsumerWidget {
  const _PartColoursDialog({
    required this.reference,
    required this.colourIds,
    required this.reviews,
    required this.kitId,
    required this.stepNumber,
  });

  final String reference;
  final List<int> colourIds;
  final Map<int, SwatchReview> reviews;
  final int? kitId;
  final int Function(int stepId) stepNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched so the boxes follow the changes.
    final all = kitId == null
        ? const <PlacedSwatch>[]
        : ref.watch(placementsProvider(kitId!)).value ?? const [];
    final placements =
        [
          for (final p in all)
            if (colourIds.contains(p.id)) p,
        ]..sort(
          (a, b) =>
              stepNumber(a.placement.stepId)
                  .compareTo(stepNumber(b.placement.stepId)),
        );
    final repo = ref.read(placementRepositoryProvider);
    return AlertDialog(
      title: Text('Pièce $reference'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in placements)
              if (reviews[p.swatchId] case final r?)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.isPainted,
                  onChanged: (v) => repo.setPainted([p.id], v ?? false),
                  fillColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.inStockText
                        : Colors.transparent,
                  ),
                  secondary: SwatchDot(number: r.swatch.number, color: r.color),
                  title: Text(
                    r.swatch.manualCode,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'étape ${stepNumber(p.placement.stepId)}'
                    '${r.paint == null ? '' : ' · ${r.paint!.label} ${r.paint!.paint.name}'}',
                  ),
                ),
          ],
        ),
      ),
      actions: [
        SwatchButton(onPressed: () => Navigator.pop(context), label: 'Fermer'),
      ],
    );
  }
}

/// A small mark for one colour of a part: full when painted, a ring when
/// still to paint.
class _ColourMark extends StatelessWidget {
  const _ColourMark({required this.color, required this.painted});

  /// ARGB colour; null when unknown (grey).
  final int? color;
  final bool painted;

  @override
  Widget build(BuildContext context) {
    final c = color == null ? AppColors.border : Color(color!);
    final light = c.computeLuminance() > 0.7;
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: painted ? c : Colors.transparent,
        border: Border.all(
          color: light ? AppColors.textSecondary : c,
          width: painted ? 1 : 2,
        ),
      ),
    );
  }
}
