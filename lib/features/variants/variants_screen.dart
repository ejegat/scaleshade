/// « Schémas » of a kit (brick 9, docs/specs_variantes.md §4): the original
/// and its variants, four at most; one of them is the active scheme, the
/// only one the workbench, the needs and the purchases follow.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_tile.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_tag.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../../core/database/enums.dart' show VariantPlacementOrigin;
import '../kits/kit_repository.dart';
import '../manual/annotations.dart' show decodeStrokes;
import '../palette/scheme.dart';
import '../placements/decal_repository.dart' show decalSheetsProvider;
import 'comparison_view.dart';
import 'matching_screen.dart';
import 'sharing.dart';
import 'variant_data.dart';
import 'variant_repository.dart';

void openVariants(BuildContext context, int kitId) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => VariantsScreen(kitId: kitId)));

/// « 3 couleurs remplacées · 2 pièces retouchées », or that nothing changed.
String variantChanges(VariantData data) {
  final replaced = {for (final t in data.targets) t.swatchId}.length;
  final retouched = data.placements
      .where((p) => p.origin == VariantPlacementOrigin.edit)
      .length;
  final hidden = data.hiddenDecals.length;
  final parts = [
    if (replaced > 0)
      '${plural(replaced, 'couleur')} remplacée${replaced > 1 ? 's' : ''}',
    if (retouched > 0)
      '${plural(retouched, 'pièce')} retouchée${retouched > 1 ? 's' : ''}',
    if (hidden > 0)
      '${plural(hidden, 'décalque')} non posé${hidden > 1 ? 's' : ''}',
  ];
  return parts.isEmpty ? 'identique à l’original' : parts.join(' · ');
}

/// « 9 à répartir · 2 à vérifier », null when nothing is left to do.
String? _sharingText(Sharing? sharing) {
  final left = sharing?.toShare.length ?? 0;
  final check = sharing?.toCheck.length ?? 0;
  return left + check == 0
      ? null
      : [
          if (left > 0) '$left à répartir',
          if (check > 0) '$check à vérifier',
        ].join(' · ');
}

/// « Choisir pour la réalisation », after a simple confirmation.
Future<void> chooseScheme(
  BuildContext context,
  WidgetRef ref,
  int kitId,
  VariantData? variant,
) async {
  final name = variant == null ? 'l’original' : '« ${variant.variant.name} »';
  final messenger = ScaffoldMessenger.of(context);
  final repository = ref.read(variantRepositoryProvider);
  final yes = await showConfirmDialog(
    context,
    title: 'Peindre selon $name ?',
    message:
        'L’établi, le planning, les besoins et les achats ne montreront plus '
        'que ce schéma. Les poses et les cases « peinte » sont gardées ; vous '
        'pourrez en changer à tout moment.',
    confirmLabel: 'Choisir ce schéma',
  );
  if (!yes) return;
  await repository.choose(kitId, variant?.id);
  messenger.showNotice('Schéma actif : $name');
}

class VariantsScreen extends ConsumerStatefulWidget {
  const VariantsScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<VariantsScreen> createState() => _VariantsScreenState();
}

class _VariantsScreenState extends ConsumerState<VariantsScreen> {
  var _comparing = false;

  int get kitId => widget.kitId;

  Future<void> _create(List<String> schemes, String? current) async {
    final choice = await showDialog<({String name, String? scheme})>(
      context: context,
      builder: (_) => _NewVariantDialog(schemes: schemes, scheme: current),
    );
    if (choice == null) return;
    final id = await ref
        .read(variantRepositoryProvider)
        .create(kitId, choice.name, baseScheme: choice.scheme);
    if (mounted) openMatching(context, kitId, id);
  }

  Future<void> _rename(VariantData variant) async {
    final name = await showTextInputDialog(
      context,
      title: 'Renommer la variante',
      label: 'Nom',
      confirmLabel: 'Renommer',
      initialValue: variant.variant.name,
    );
    if (name == null) return;
    await ref.read(variantRepositoryProvider).rename(variant.id, name);
  }

  /// The copy keeps everything but the decals of a sheet kept for the
  /// first one, which the notice says.
  Future<void> _duplicate(VariantData variant, Set<String> names) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(variantRepositoryProvider);
    final hasSheet =
        ref
            .read(decalSheetsProvider(kitId))
            .value
            ?.any((s) => s.variantId == variant.id) ??
        false;
    final base = variant.variant.name;
    var proposed = '$base (copie)';
    for (var n = 2; names.contains(proposed); n++) {
      proposed = '$base (copie $n)';
    }
    final name = await showTextInputDialog(
      context,
      title: 'Dupliquer « $base »',
      label: 'Nom de la copie',
      confirmLabel: 'Dupliquer',
      initialValue: proposed,
    );
    if (name == null) return;
    final id = await repository.duplicate(variant.id, name);
    messenger.showNotice(
      '« $name » créée'
      '${hasSheet ? ' ; la planche de décalques reste à « $base »' : ''}',
      onUndo: () => repository.delete(id),
    );
  }

  Future<void> _delete(VariantData variant) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(variantRepositoryProvider);
    final removed = await repository.delete(variant.id);
    final strokes = removed.notes.fold(
      0,
      (n, page) => n + decodeStrokes(page.annotations).length,
    );
    messenger.showNotice(
      '« ${variant.variant.name} » supprimée'
      '${strokes > 0 ? ' avec ${plural(strokes, 'trait')} de notes' : ''}'
      '${removed.wasActive ? ' : l’original redevient le schéma actif' : ''}',
      onUndo: () => repository.restore(removed),
    );
  }

  @override
  Widget build(BuildContext context) {
    // For « Dupliquer », which reads them.
    ref.watch(decalSheetsProvider(kitId));
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == kitId)
        .firstOrNull;
    final original = ref.watch(schemeProvider((kitId: kitId, variantId: null)));
    final variants = ref.watch(variantsProvider(kitId)).value;
    if (kit == null) return const Scaffold();
    if (original == null || variants == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final activeId = variants.any((v) => v.id == kit.activeVariantId)
        ? kit.activeVariantId
        : null;
    final full = variants.length >= maxVariants;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: 'Schémas · ${kit.name}'),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 12, 32, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilterTabs<bool>(
                  options: const [
                    FilterOption(false, 'Schémas'),
                    FilterOption(true, 'Comparaison'),
                  ],
                  selected: _comparing,
                  onSelected: (v) => setState(() => _comparing = v),
                ),
              ),
            ),
            if (_comparing)
              Expanded(child: ComparisonView(kitId: kitId))
            else ...[
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
                  children: [
                    _SchemeRow(
                      key: const Key('scheme-original'),
                      title: 'Original',
                      details: [
                        original.scheme == null
                            ? 'le schéma de la notice'
                            : 'schéma ${original.scheme} de la notice',
                        plural(original.summary.total, 'couleur'),
                      ].join(' · '),
                      toBuy: original.summary.toBuy.length,
                      active: activeId == null,
                      onChoose: () => chooseScheme(context, ref, kitId, null),
                    ),
                    for (final v in variants)
                      _SchemeRow(
                        key: ValueKey('scheme-${v.id}'),
                        title: v.variant.name,
                        details: [
                          if (v.variant.baseScheme case final base?)
                            'part du schéma $base',
                          variantChanges(v),
                          ?_sharingText(
                            ref.watch(
                              sharingProvider((kitId: kitId, variantId: v.id)),
                            ),
                          ),
                        ].join(' · '),
                        toBuy:
                            ref
                                .watch(
                                  schemeProvider((
                                    kitId: kitId,
                                    variantId: v.id,
                                  )),
                                )
                                ?.summary
                                .toBuy
                                .length ??
                            0,
                        active: activeId == v.id,
                        onTap: () => openMatching(context, kitId, v.id),
                        onChoose: () => chooseScheme(context, ref, kitId, v),
                        onRename: () => _rename(v),
                        onDuplicate: full
                            ? null
                            : () => _duplicate(v, {
                                for (final v in variants) v.variant.name,
                              }),
                        onDelete: () => _delete(v),
                      ),
                    if (variants.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: NuancierMetrics.gapM,
                        ),
                        child: Text(
                          'Une variante part de l’original et n’en garde que '
                          'les différences : une couleur remplacée partout, une '
                          'pièce peinte autrement.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (full) ...[
                      const Text(
                        '4 variantes au plus : supprime-en une',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: NuancierMetrics.gapL),
                    ],
                    SwatchButton(
                      label: 'Nouvelle variante',
                      onPressed: full
                          ? null
                          : () => _create(original.schemes, original.scheme),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SchemeRow extends StatelessWidget {
  const _SchemeRow({
    super.key,
    required this.title,
    required this.details,
    required this.toBuy,
    required this.active,
    required this.onChoose,
    this.onTap,
    this.onRename,
    this.onDuplicate,
    this.onDelete,
  });

  final String title;
  final String details;

  /// Paints this scheme lacks.
  final int toBuy;
  final bool active;
  final VoidCallback onChoose;
  final VoidCallback? onTap;
  final VoidCallback? onRename;

  /// Null for the original, and once there are four variants.
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return NuancierTile(
      selected: active,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(NuancierMetrics.gapL),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: NuancierMetrics.gapXs),
                  Text(
                    [
                      details,
                      if (toBuy > 0) '${plural(toBuy, 'peinture')} à acheter',
                    ].join(' · '),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: NuancierMetrics.gapL),
            if (onRename != null) ...[
              UnderlineButton(label: 'Renommer', onPressed: onRename),
              const SizedBox(width: NuancierMetrics.gapL),
              UnderlineButton(label: 'Dupliquer', onPressed: onDuplicate),
              const SizedBox(width: NuancierMetrics.gapL),
            ],
            if (onDelete != null) ...[
              UnderlineButton(
                label: 'Supprimer',
                destructive: true,
                onPressed: onDelete,
              ),
              const SizedBox(width: NuancierMetrics.gapL),
            ],
            if (active)
              StatusTag.custom(
                label: 'Schéma actif',
                color: context.nuancier.ink,
                icon: Icons.check,
              )
            else
              UnderlineButton(
                label: 'Choisir pour la réalisation',
                onPressed: onChoose,
              ),
          ],
        ),
      ),
    );
  }
}

/// Name of a new variant, and the scheme it starts from when the manual has
/// several.
class _NewVariantDialog extends StatefulWidget {
  const _NewVariantDialog({required this.schemes, required this.scheme});

  final List<String> schemes;
  final String? scheme;

  @override
  State<_NewVariantDialog> createState() => _NewVariantDialogState();
}

class _NewVariantDialogState extends State<_NewVariantDialog> {
  final _name = TextEditingController();
  late String? _scheme = widget.scheme;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, (name: name, scheme: _scheme));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouvelle variante'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nom',
                hintText: 'ex. Désert',
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _done(),
            ),
            if (widget.schemes.length > 1) ...[
              const SizedBox(height: NuancierMetrics.gapL),
              FilterGroup(
                title: 'Part du schéma',
                child: FilterTabs<String?>(
                  options: [for (final s in widget.schemes) FilterOption(s, s)],
                  selected: _scheme,
                  onSelected: (s) => setState(() => _scheme = s),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(
          label: 'Créer',
          onPressed: _name.text.trim().isEmpty ? null : _done,
        ),
      ],
    );
  }
}
