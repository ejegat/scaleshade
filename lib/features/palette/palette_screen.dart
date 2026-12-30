import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/status_tag.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../kits/preparation.dart';
import '../../core/database/app_database.dart'
    show Kit, MatchConfidence, SchemeVariant;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/swatch_dot.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../kits/kit_repository.dart';
import '../manual/kit_header.dart';
import '../catalog/match_repository.dart';
import '../placements/placement_screen.dart';
import '../shopping/shopping_screen.dart' show openShoppingList;
import 'paint_picker_dialog.dart';
import 'palette_repository.dart';
import 'palette_review.dart';
import 'scheme.dart';
import '../stock/pot_count.dart';
import 'swatch_dialog.dart';
import '../variants/matching_screen.dart';
import '../variants/variant_data.dart' show SwatchLabel, VariantSwatch;
import '../variants/variants_screen.dart';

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

    // The colours shown go through resolveScheme, like every screen.
    final resolved = ref.watch(resolvedSchemeProvider(kitId));
    final schemes = resolved?.schemes ?? const <String>[];
    final scheme = resolved?.scheme;
    final reviews = resolved?.reviews ?? const <SwatchReview>[];
    final summary = resolved?.summary ?? PaletteSummary(const []);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: PrepStep.palette),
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
                        variant: resolved?.variant,
                      ),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 320,
                      child: _ReviewPanel(kitId: kitId, summary: summary),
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
    required this.variant,
  });

  /// The active variant (brick 9); its colours are set in « Schémas ».
  final SchemeVariant? variant;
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
        title: 'Supprimer la couleur n° ${review.swatch.label} ?',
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
                    if (variant case final variant?)
                      Padding(
                        padding: const EdgeInsets.only(
                          right: NuancierMetrics.gapL,
                        ),
                        child: Text(
                          '« ${variant.name} », variante '
                          '${variant.baseScheme == null ? 'de l’original' : 'du schéma ${variant.baseScheme}'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )
                    else if (schemes.isEmpty) ...[
                      const Text(
                        'un seul',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: 12),
                    ],
                    if (variant == null && schemes.isNotEmpty) ...[
                      FilterTabs<String?>(
                        options: [for (final s in schemes) FilterOption(s, s)],
                        selected: scheme,
                        onSelected: (s) => ref
                            .read(paletteRepositoryProvider)
                            .setScheme(kit.id, s),
                      ),
                      const SizedBox(width: NuancierMetrics.gapL),
                    ],
                    if (variant == null) ...[
                      UnderlineButton(
                        label: 'Schéma',
                        icon: Icons.add,
                        onPressed: () => _addScheme(context, ref),
                      ),
                      const SizedBox(width: NuancierMetrics.gapL),
                    ],
                    UnderlineButton(
                      label: 'Variantes',
                      onPressed: () => openVariants(context, kit.id),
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
            onRowTap: (i) => reviews[i].swatch is VariantSwatch
                ? openMatching(context, kit.id, variant!.id)
                : _editSwatch(context, ref, reviews[i]),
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
          child: UnderlineButton(
            label: 'Ajouter une couleur',
            icon: Icons.add,
            onPressed: () => _addSwatch(context, ref),
          ),
        ),
      ],
    );
  }

  List<Widget> _cells(BuildContext context, WidgetRef ref, SwatchReview r) {
    final swatch = r.swatch;
    final myChoice = r.status == SwatchStatus.myChoice;
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: SwatchDot(number: swatch.label, color: r.color),
      ),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: swatch.manualCode,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (myChoice)
              const TextSpan(
                text: '  → mon choix',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              )
            // Only worth saying when it is not the scheme shown.
            else if (swatch.scheme != null && swatch.scheme != scheme)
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
      Align(alignment: Alignment.centerLeft, child: paintStatusTag(r)),
      Align(
        alignment: Alignment.centerRight,
        // The pot of a variant's colour is set in its own screen.
        child: swatch is VariantSwatch
            ? UnderlineButton(
                onPressed: () => openMatching(context, kit.id, variant!.id),
                label: 'Variante',
              )
            : UnderlineButton(
                onPressed: () => _choosePaint(context, ref, r),
                icon: Icons.swap_horiz,
                label: r.paint == null && !r.isChosen ? 'Choisir' : 'Changer',
              ),
      ),
    ];
  }
}

/// "Tamiya XF-1 Flat Black · pot ouvert", "À acheter : …" or "Aucune
/// peinture".
String _paintText(SwatchReview r) {
  final paint = r.paint;
  if (paint == null) return 'Aucune peinture : choisissez-en une';
  final name = paint.labelWithName;
  if (r.status == SwatchStatus.missing) return 'À acheter : $name';
  return '$name · ${stockText(paint.stock)}';
}

/// Whether a colour can be painted, as the palette says it.
Widget paintStatusTag(SwatchReview r) {
  return switch (r.status) {
    SwatchStatus.inStock => const StatusTag(
      tone: StatusTone.inStock,
      label: 'En stock',
    ),
    SwatchStatus.equivalent when r.confidence == MatchConfidence.approximate =>
      const StatusTag.custom(
        label: 'Équivalent approchant',
        color: AppColors.partialText,
        icon: Icons.compare_arrows,
      ),
    SwatchStatus.equivalent => StatusTag.custom(
      label: r.confidence == MatchConfidence.exact
          ? 'Équivalent exact'
          : 'Équivalent proche',
      color: AppColors.closeMatchText,
      icon: Icons.compare_arrows,
    ),
    SwatchStatus.myChoice => const StatusTag.custom(
      label: 'Mon choix',
      color: AppColors.myChoiceText,
      icon: Icons.person_outline,
    ),
    SwatchStatus.missing => const StatusTag(
      tone: StatusTone.missing,
      label: 'Manquante',
    ),
  };
}

/// Right panel: counts by status and the way to the shopping list, where
/// the missing paints go by themselves (computed).
class _ReviewPanel extends ConsumerWidget {
  const _ReviewPanel({required this.kitId, required this.summary});

  final int kitId;
  final PaletteSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missing = summary.count(SwatchStatus.missing);
    final toBuy = summary.toBuy.length;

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
            if (toBuy > 0) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: UnderlineButton(
                  onPressed: () => openShoppingList(context),
                  icon: Icons.shopping_cart_outlined,
                  label: 'Voir la liste d’achats',
                ),
              ),
            ],
            if (summary.missingWithoutPaint > 0) ...[
              const SizedBox(height: 8),
              Text(
                summary.missingWithoutPaint == 1
                    ? '1 couleur sans peinture du nuancier : choisissez-en '
                          'une pour pouvoir l’acheter.'
                    : '${summary.missingWithoutPaint} couleurs sans peinture '
                          'du nuancier : choisissez-en une pour pouvoir les '
                          'acheter.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.missingText,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'La palette reste modifiable pendant le montage. Les teintes '
              'à l’écran sont indicatives.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const Spacer(),
            SwatchButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (_) => PlacementScreen(kitId: kitId),
                ),
                (route) => route.isFirst,
              ),
              label: 'Poser les pastilles',
            ),
          ],
        ),
      ),
    );
  }
}
