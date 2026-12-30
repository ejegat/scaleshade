/// « Correspondance » of a variant (brick 9, docs/specs_variantes.md §4):
/// one line per colour of the original and what it becomes; the line chosen
/// shows its parts on the manual, and its actions.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/swatch_dot.dart';
import '../kits/kit_repository.dart';
import '../manual/manual_repository.dart';
import '../palette/paint_picker_dialog.dart';
import '../palette/palette_review.dart';
import '../palette/palette_screen.dart' show paintStatusTag;
import '../palette/scheme.dart';
import '../placements/placement_repository.dart';
import '../placements/placement_screen.dart';
import '../catalog/match_repository.dart';
import 'target_dialog.dart';
import 'variant_data.dart';
import 'variant_repository.dart';
import 'variants_screen.dart' show chooseScheme, variantChanges;

void openMatching(BuildContext context, int kitId, int variantId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchingScreen(kitId: kitId, variantId: variantId),
      ),
    );

/// A point of the manual where a colour is used.
typedef _Spot = ({int pageId, double x, double y});

class MatchingScreen extends ConsumerStatefulWidget {
  const MatchingScreen({
    super.key,
    required this.kitId,
    required this.variantId,
  });

  final int kitId;
  final int variantId;

  @override
  ConsumerState<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends ConsumerState<MatchingScreen> {
  int? _swatchId;

  /// Page shown among those where the colour is used.
  int _page = 0;

  VariantRepository get _repo => ref.read(variantRepositoryProvider);

  void _notice(String text, VariantSnapshot before) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showNotice(text, onUndo: () => _repo.restore(before));
  }

  Future<void> _replace(
    SwatchReview original,
    List<SwatchReview> palette,
    int parts,
  ) async {
    final choice = await showTargetDialog(
      context,
      from: original,
      others: [
        for (final r in palette)
          if (r.swatch.id != original.swatch.id) r,
      ],
      subtitle: '${plural(parts, 'pièce')} concernée${parts > 1 ? 's' : ''}',
    );
    final id = original.swatch.id;
    final before = switch (choice) {
      null => null,
      ColourTarget(:final asked) => await _repo.replaceColour(
        widget.variantId,
        id,
        asked,
      ),
      SwatchTarget(:final swatchId) => await _repo.replaceBySwatch(
        widget.variantId,
        id,
        swatchId,
      ),
    };
    if (before != null) {
      _notice('${original.swatch.manualCode} remplacée partout', before);
    }
  }

  Future<void> _keep(SwatchReview original) async {
    final before = await _repo.keepColour(widget.variantId, original.swatch.id);
    _notice('${original.swatch.manualCode} reste comme l’original', before);
  }

  Future<void> _changePot(SwatchReview target) async {
    final pick = await showPaintPicker(context, review: target);
    if (pick == null) return;
    final asked = target.manualPaint;
    if (pick.remember != null && asked != null && pick.paintId != null) {
      await ref
          .read(matchRepositoryProvider)
          .savePersonal(asked.paint.id, pick.paintId!, pick.remember!);
    }
    await _repo.choosePot(-target.swatch.id, pick.paintId);
  }

  @override
  Widget build(BuildContext context) {
    final kitId = widget.kitId;
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == kitId)
        .firstOrNull;
    final scheme = ref.watch(
      schemeProvider((kitId: kitId, variantId: widget.variantId)),
    );
    final data = scheme?.colours.data;
    if (kit == null || scheme == null || data == null) {
      return const Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'Variante'),
              Expanded(child: Center(child: CircularProgressIndicator())),
            ],
          ),
        ),
      );
    }

    final palette = [
      for (final s in swatchesOfScheme(scheme.colours.swatches, scheme.scheme))
        if (s is! VariantSwatch) scheme.all[s.id]!,
    ]..sort((a, b) => compareSwatches(a.swatch, b.swatch));
    final added = [
      for (final r in scheme.reviews)
        if (r.swatch case VariantSwatch(:final colour)
            when colour.fromSwatchId == null)
          r,
    ];
    final placed = ref.watch(placedPartsProvider(kitId)).value ?? const [];
    final marks = ref.watch(colourMarksProvider(kitId)).value ?? const [];
    final partsOf = <int, Set<int>>{};
    final spots = <int, List<_Spot>>{};
    for (final p in placed) {
      for (final c in p.colours) {
        partsOf.putIfAbsent(c.swatchId, () => {}).add(p.part.id);
        spots.putIfAbsent(c.swatchId, () => []).add((
          pageId: p.placement.pageId,
          x: p.placement.x,
          y: p.placement.y,
        ));
      }
    }
    for (final m in marks) {
      spots.putIfAbsent(m.swatchId, () => []).add((
        pageId: m.pageId,
        x: m.left + m.width / 2,
        y: m.top + m.height / 2,
      ));
    }
    SwatchReview targetOf(SwatchReview r) =>
        scheme.byOriginal[r.swatch.id] ?? r;
    final chosen =
        palette.where((r) => r.swatch.id == _swatchId).firstOrNull ??
        palette.firstOrNull;
    final active = kit.activeVariantId == widget.variantId;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: 'Variante : ${data.variant.name} · ${kit.name}',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 16, 32, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  [
                                    if (data.variant.baseScheme case final b?)
                                      'part du schéma $b',
                                    variantChanges(data),
                                    if (active) 'schéma actif',
                                  ].join(' · '),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              if (!active)
                                UnderlineButton(
                                  label: 'Choisir pour la réalisation',
                                  onPressed: () =>
                                      chooseScheme(context, ref, kitId, data),
                                ),
                            ],
                          ),
                          const SizedBox(height: NuancierMetrics.gapS),
                          Expanded(
                            child: ListTable(
                              columns: const [
                                TableColumn('Original', width: 170),
                                TableColumn('Dans la variante'),
                                TableColumn('Pièces', width: 70),
                                TableColumn('Pot', width: 190),
                              ],
                              rowCount: palette.length + added.length,
                              onRowTap: (i) => setState(() {
                                if (i >= palette.length) return;
                                _swatchId = palette[i].swatch.id;
                                _page = 0;
                              }),
                              cellsOf: (i) => i < palette.length
                                  ? _cells(
                                      palette[i],
                                      targetOf(palette[i]),
                                      partsOf[palette[i].swatch.id]?.length ??
                                          0,
                                      palette[i] == chosen,
                                    )
                                  : _addedCells(
                                      added[i - palette.length],
                                      scheme.colours
                                          .partsOf(placed)
                                          .where(
                                            (p) => p.colours.any(
                                              (c) =>
                                                  c.swatchId ==
                                                  added[i - palette.length]
                                                      .swatch
                                                      .id,
                                            ),
                                          )
                                          .length,
                                    ),
                              footer: TableHint(
                                palette.isEmpty
                                    ? 'La palette de la maquette est vide : '
                                          'saisissez d’abord ses couleurs.'
                                    : 'Touchez une couleur pour voir ses '
                                          'pièces et la remplacer.',
                              ),
                            ),
                          ),
                          const SizedBox(height: NuancierMetrics.gapM),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: UnderlineButton(
                              label: 'Retoucher étape par étape',
                              icon: Icons.edit_outlined,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PlacementScreen(
                                    kitId: kitId,
                                    variantId: widget.variantId,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (chosen != null) ...[
                      const SizedBox(width: NuancierMetrics.gapL),
                      SizedBox(
                        width: 360,
                        child: _detail(
                          chosen,
                          targetOf(chosen),
                          scheme,
                          palette,
                          partsOf[chosen.swatch.id]?.length ?? 0,
                          spots[chosen.swatch.id] ?? const [],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _cells(
    SwatchReview original,
    SwatchReview target,
    int parts,
    bool chosen,
  ) {
    final replaced = target.swatch.id != original.swatch.id;
    return [
      Row(
        children: [
          SwatchDot(number: original.swatch.label, color: original.color),
          const SizedBox(width: NuancierMetrics.gapS),
          Expanded(
            child: Text(
              original.swatch.manualCode,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                decoration: chosen ? TextDecoration.underline : null,
                decorationThickness: 2,
              ),
            ),
          ),
        ],
      ),
      replaced
          ? _colour(target)
          : const Text(
              'inchangée',
              style: TextStyle(color: AppColors.textSecondary),
            ),
      Text('$parts'),
      Align(alignment: Alignment.centerLeft, child: paintStatusTag(target)),
    ];
  }

  List<Widget> _addedCells(SwatchReview review, int parts) => [
    const Text('ajoutée', style: TextStyle(color: AppColors.textSecondary)),
    _colour(review),
    Text('$parts'),
    Align(alignment: Alignment.centerLeft, child: paintStatusTag(review)),
  ];

  /// « → 5a XF-1 · Tamiya XF-1 Flat Black ».
  Widget _colour(SwatchReview review) => Row(
    children: [
      const Icon(Icons.arrow_forward, size: 18, color: AppColors.textSecondary),
      const SizedBox(width: NuancierMetrics.gapS),
      SwatchDot(number: review.swatch.label, color: review.color),
      const SizedBox(width: NuancierMetrics.gapS),
      Expanded(
        child: Text(
          review.paint?.labelWithName ?? review.swatch.manualCode,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );

  Widget _detail(
    SwatchReview original,
    SwatchReview target,
    ResolvedScheme scheme,
    List<SwatchReview> palette,
    int parts,
    List<_Spot> spots,
  ) {
    final replaced = scheme.colours.isReplaced(original.swatch.id);
    final pages = {
      for (final p
          in ref.watch(manualPagesProvider(widget.kitId)).value ??
              const <ManualPage>[])
        p.id: p,
    };
    final used = {
      for (final s in spots)
        if (pages.containsKey(s.pageId)) s.pageId,
    }.toList()..sort((a, b) => pages[a]!.pageNumber - pages[b]!.pageNumber);
    final index = used.isEmpty ? 0 : _page.clamp(0, used.length - 1);
    final store = ref.watch(photoStoreProvider).value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NuancierMetrics.gapL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              original.manualPaint?.labelWithName ?? original.swatch.manualCode,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: NuancierMetrics.gapXs),
            Text(
              '${plural(parts, 'pièce')} · '
              '${replaced ? 'remplacée' : 'inchangée'}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            Expanded(
              child: used.isEmpty || store == null
                  ? const Center(
                      child: Text(
                        'Couleur posée nulle part sur la notice.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : _PagePreview(
                      page: pages[used[index]]!,
                      store: store,
                      spots: [
                        for (final s in spots)
                          if (s.pageId == used[index]) s,
                      ],
                    ),
            ),
            if (used.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: index > 0
                        ? () => setState(() => _page = index - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Page précédente',
                  ),
                  Text(
                    'page ${pages[used[index]]!.pageNumber} '
                    '(${index + 1} sur ${used.length})',
                  ),
                  IconButton(
                    onPressed: index < used.length - 1
                        ? () => setState(() => _page = index + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Page suivante',
                  ),
                ],
              ),
            const SizedBox(height: NuancierMetrics.gapM),
            if (replaced)
              Wrap(
                spacing: NuancierMetrics.gapL,
                children: [
                  UnderlineButton(
                    label: 'Revenir à l’original',
                    onPressed: () => _keep(original),
                  ),
                  if (target.swatch is VariantSwatch)
                    UnderlineButton(
                      label: 'Changer de pot',
                      onPressed: () => _changePot(target),
                    ),
                ],
              ),
            const SizedBox(height: NuancierMetrics.gapS),
            SwatchButton(
              label: replaced ? 'Changer la couleur' : 'Remplacer la couleur',
              onPressed: () => _replace(original, palette, parts),
            ),
          ],
        ),
      ),
    );
  }
}

/// A page of the manual, small, with a ring on each place of a colour.
class _PagePreview extends StatelessWidget {
  const _PagePreview({
    required this.page,
    required this.store,
    required this.spots,
  });

  final ManualPage page;
  final PhotoStore store;
  final List<_Spot> spots;

  static const _ring = 22.0;

  @override
  Widget build(BuildContext context) {
    final (w, h) = (page.imageWidth, page.imageHeight);
    return Center(
      child: AspectRatio(
        aspectRatio: w > 0 && h > 0 ? w / h : 210 / 297,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Image.file(
                  store.fileOf(page.imagePath),
                  fit: BoxFit.fill,
                  cacheWidth: 900,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: AppColors.background),
                ),
              ),
              for (final s in spots)
                Positioned(
                  left: s.x * box.maxWidth - _ring / 2,
                  top: s.y * box.maxHeight - _ring / 2,
                  width: _ring,
                  height: _ring,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.accent, width: 3),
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
