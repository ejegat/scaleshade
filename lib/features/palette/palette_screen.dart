import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Kit, MatchConfidence;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../catalog/catalog_repository.dart';
import '../kits/kit_repository.dart';
import '../manual/kit_header.dart';
import '../catalog/match_repository.dart';
import '../placements/placement_screen.dart';
import 'paint_picker_dialog.dart';
import 'palette_repository.dart';
import 'palette_review.dart';
import 'swatch_dialog.dart';

/// Screen 3: the kit's palette compared with the stock, and the review
/// ("bilan") that sends the missing colours to the shopping list.
class PaletteScreen extends ConsumerWidget {
  const PaletteScreen({super.key, required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kits = ref.watch(kitsProvider);
    final kit = kits.value?.where((k) => k.id == kitId).firstOrNull;
    if (kits.hasValue && kit == null) {
      // The kit was deleted from its form: leave its palette too.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final route = ModalRoute.of(context);
        if (context.mounted && route != null && route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      });
      return const Scaffold();
    }
    if (kit == null) return const Scaffold();

    final swatches = ref.watch(swatchesProvider(kitId)).value ?? const [];
    final catalog = ref.watch(catalogProvider).value ?? const [];
    final matches = ref.watch(matchesProvider).value ?? MatchIndex.empty;
    final onList = ref.watch(shoppingPaintIdsProvider).value ?? const {};

    final schemes = schemesOf(swatches, kit.scheme);
    // The kit's scheme, or the first one when none is chosen yet.
    final scheme = schemes.contains(kit.scheme)
        ? kit.scheme
        : schemes.firstOrNull;
    final byId = {for (final e in catalog) e.paint.id: e};
    final reviews = [
      for (final s in swatchesOfScheme(swatches, scheme))
        reviewSwatch(s, byId, matches),
    ];
    final summary = PaletteSummary(reviews);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: '3 Palette'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _PaletteSection(
                        kit: kit,
                        schemes: schemes,
                        scheme: scheme,
                        reviews: reviews,
                      ),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 320,
                      child: _ReviewPanel(
                        kitId: kitId,
                        summary: summary,
                        onList: onList,
                      ),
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
}

/// Left part: scheme choice, one row per colour, "+ Ajouter une couleur".
class _PaletteSection extends ConsumerWidget {
  const _PaletteSection({
    required this.kit,
    required this.schemes,
    required this.scheme,
    required this.reviews,
  });

  final Kit kit;
  final List<String> schemes;
  final String? scheme;
  final List<SwatchReview> reviews;

  Future<void> _addScheme(BuildContext context, WidgetRef ref) async {
    final name = await showTextInputDialog(
      context,
      title: 'Nouveau schéma',
      label: 'Lettre ou nom du schéma (ex. A)',
      confirmLabel: 'Ajouter',
    );
    if (name == null) return;
    await ref
        .read(paletteRepositoryProvider)
        .setScheme(kit.id, name.toUpperCase());
  }

  Future<void> _addSwatch(BuildContext context, WidgetRef ref) async {
    final edit = await showSwatchDialog(
      context,
      schemes: schemes,
      // A new colour belongs to every scheme unless Eric says otherwise.
      defaultScheme: null,
    );
    if (edit == null) return;
    await ref
        .read(paletteRepositoryProvider)
        .addSwatch(
          kitId: kit.id,
          manualCode: edit.code,
          manualPaintId: edit.manualPaintId,
          scheme: edit.scheme,
        );
  }

  Future<void> _editSwatch(
    BuildContext context,
    WidgetRef ref,
    SwatchReview review,
  ) async {
    final repo = ref.read(paletteRepositoryProvider);
    final edit = await showSwatchDialog(
      context,
      schemes: schemes,
      swatch: review.swatch,
    );
    if (edit == null || !context.mounted) return;
    if (edit.delete) {
      final yes = await showConfirmDialog(
        context,
        title: 'Supprimer la couleur n° ${review.swatch.number} ?',
        message:
            'La couleur ${review.swatch.manualCode} sort de la palette et '
            'les couleurs suivantes sont renumérotées.',
        confirmLabel: 'Supprimer',
      );
      if (yes) await repo.deleteSwatch(review.swatch);
      return;
    }
    await repo.updateSwatch(
      review.swatch,
      manualCode: edit.code,
      manualPaintId: edit.manualPaintId,
      scheme: edit.scheme,
    );
  }

  Future<void> _choosePaint(
    BuildContext context,
    WidgetRef ref,
    SwatchReview review,
  ) async {
    final pick = await showPaintPicker(context, review: review);
    if (pick == null) return;
    final manual = review.manualPaint;
    if (pick.remember != null && manual != null && pick.paintId != null) {
      await ref
          .read(matchRepositoryProvider)
          .savePersonal(manual.paint.id, pick.paintId!, pick.remember!);
    }
    await ref
        .read(paletteRepositoryProvider)
        .choosePaint(review.swatch.id, pick.paintId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              'Schéma de décoration',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (schemes.isEmpty) ...[
                      const Text(
                        'un seul',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: 12),
                    ],
                    for (final s in schemes) ...[
                      PillButton(
                        label: s,
                        selected: s == scheme,
                        onTap: () => ref
                            .read(paletteRepositoryProvider)
                            .setScheme(kit.id, s),
                      ),
                      const SizedBox(width: 10),
                    ],
                    PillButton(
                      label: '+ Schéma',
                      dashed: true,
                      onTap: () => _addScheme(context, ref),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListTable(
            columns: const [
              TableColumn('Couleur', width: 72),
              TableColumn('Notice', width: 150),
              TableColumn('Ma peinture'),
              TableColumn('Statut', width: 200),
              TableColumn('', width: 120),
            ],
            rowCount: reviews.length,
            onRowTap: (i) => _editSwatch(context, ref, reviews[i]),
            cellsOf: (i) => _cells(context, ref, reviews[i]),
            footer: reviews.isEmpty
                ? const TableHint(
                    'Aucune couleur pour l’instant. Ajoutez une à une les '
                    'couleurs du tableau de la notice : l’appli propose la '
                    'peinture de votre stock, ou un équivalent.',
                  )
                : const TableHint(
                    'Touchez une ligne pour corriger son code ou son schéma.',
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: PillButton(
            label: '+ Ajouter une couleur',
            dashed: true,
            onTap: () => _addSwatch(context, ref),
          ),
        ),
      ],
    );
  }

  List<Widget> _cells(BuildContext context, WidgetRef ref, SwatchReview r) {
    final swatch = r.swatch;
    final variant = r.status == SwatchStatus.myChoice;
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: SwatchDot(number: swatch.number, color: r.color),
      ),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: swatch.manualCode,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (variant)
              const TextSpan(
                text: '  → variante',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              )
            else if (swatch.scheme != null)
              TextSpan(
                text: '  schéma ${swatch.scheme}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        overflow: TextOverflow.ellipsis,
      ),
      Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Text(
          _paintText(r),
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
          style: TextStyle(
            fontSize: 15,
            color: r.status == SwatchStatus.missing
                ? AppColors.textSecondary
                : AppColors.text,
          ),
        ),
      ),
      Align(alignment: Alignment.centerLeft, child: _statusChip(r)),
      SizedBox(
        height: 40,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(kMinTouchTarget, 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => _choosePaint(context, ref, r),
          child: Text(r.paint == null && !r.isChosen ? 'Choisir' : 'Changer'),
        ),
      ),
    ];
  }
}

/// "Tamiya XF-1 Flat Black · 2 pots", "À acheter : …" or "Aucune peinture".
String _paintText(SwatchReview r) {
  final paint = r.paint;
  if (paint == null) return 'Aucune peinture : choisissez-en une';
  final name = '${paint.label} ${paint.paint.name}';
  if (r.status == SwatchStatus.missing) return 'À acheter : $name';
  final stock = paint.stock!;
  final open = stock.openCount == 0
      ? ''
      : stock.openCount >= stock.potCount
      ? ' (ouvert)'
      : ' (dont ${stock.openCount} ouvert)';
  return '$name · ${plural(stock.potCount, 'pot')}$open';
}

Widget _statusChip(SwatchReview r) {
  return switch (r.status) {
    SwatchStatus.inStock => const StatusChip(
      label: 'En stock',
      background: AppColors.inStock,
      foreground: AppColors.inStockText,
    ),
    SwatchStatus.equivalent when r.confidence == MatchConfidence.approximate =>
      const StatusChip(
        label: 'Équivalent approchant',
        background: AppColors.partial,
        foreground: AppColors.partialText,
      ),
    SwatchStatus.equivalent => StatusChip(
      label: r.confidence == MatchConfidence.exact
          ? 'Équivalent exact'
          : 'Équivalent proche',
      background: AppColors.closeMatch,
      foreground: AppColors.closeMatchText,
    ),
    SwatchStatus.myChoice => const StatusChip(
      label: 'Mon choix',
      background: AppColors.myChoice,
      foreground: AppColors.myChoiceText,
    ),
    SwatchStatus.missing => const StatusChip(
      label: 'Manquante',
      background: AppColors.missing,
      foreground: AppColors.missingText,
    ),
  };
}

/// Right panel: counts by status and "Ajouter à la liste d'achats".
class _ReviewPanel extends ConsumerWidget {
  const _ReviewPanel({
    required this.kitId,
    required this.summary,
    required this.onList,
  });

  final int kitId;
  final PaletteSummary summary;

  /// Paints already on the shopping list.
  final Set<int> onList;

  Future<void> _addToList(
    BuildContext context,
    WidgetRef ref,
    List<int> ids,
  ) async {
    final added = await ref
        .read(paletteRepositoryProvider)
        .addToShoppingList(ids);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 1
              ? '1 couleur ajoutée à la liste d’achats.'
              : '$added couleurs ajoutées à la liste d’achats.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missing = summary.count(SwatchStatus.missing);
    final toBuy = [for (final e in summary.toBuy) e.paint.id];
    final notYetOnList = [
      for (final id in toBuy)
        if (!onList.contains(id)) id,
    ];

    Widget line(String label, int count, {Color? color}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DefaultTextStyle.merge(
          style: TextStyle(fontSize: 15, color: color),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(
                '$count',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bilan', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${summary.total} '),
                  TextSpan(
                    text: summary.total > 1 ? 'couleurs' : 'couleur',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 40,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
            const SizedBox(height: 16),
            line('En stock', summary.count(SwatchStatus.inStock)),
            line('Équivalents', summary.count(SwatchStatus.equivalent)),
            line('Mes choix', summary.count(SwatchStatus.myChoice)),
            line(
              missing > 1 ? 'Manquantes' : 'Manquante',
              missing,
              color: missing > 0 ? AppColors.missingText : null,
            ),
            const SizedBox(height: 6),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.text),
              ),
              onPressed: notYetOnList.isEmpty
                  ? null
                  : () => _addToList(context, ref, notYetOnList),
              child: Text(
                toBuy.isNotEmpty && notYetOnList.isEmpty
                    ? 'Déjà dans la liste d’achats'
                    : 'Ajouter à la liste d’achats',
              ),
            ),
            if (notYetOnList.isNotEmpty &&
                notYetOnList.length < toBuy.length) ...[
              const SizedBox(height: 8),
              Text(
                '${toBuy.length - notYetOnList.length} déjà dans la liste.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (summary.missingWithoutPaint > 0) ...[
              const SizedBox(height: 8),
              Text(
                summary.missingWithoutPaint == 1
                    ? '1 couleur sans peinture du catalogue : choisissez-en '
                          'une pour pouvoir l’acheter.'
                    : '${summary.missingWithoutPaint} couleurs sans peinture '
                          'du catalogue : choisissez-en une pour pouvoir les '
                          'acheter.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.missingText,
                ),
              ),
            ],
            const Spacer(),
            const Text(
              'La palette reste modifiable pendant le montage. Les teintes '
              'à l’écran sont indicatives.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (_) => PlacementScreen(kitId: kitId),
                ),
                (route) => route.isFirst,
              ),
              child: const Text('Poser les pastilles'),
            ),
          ],
        ),
      ),
    );
  }
}
