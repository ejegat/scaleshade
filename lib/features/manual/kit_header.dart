import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Kit, KitStatus;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../kits/kit_form_screen.dart';
import '../kits/kit_repository.dart';
import '../kits/launch_dialog.dart';
import '../kits/preparation.dart';
import '../needs/needs_screen.dart';
import '../palette/palette_screen.dart';
import '../palette/scheme.dart';
import '../parts/parts_screen.dart';
import '../placements/placement_screen.dart';
import '../reading/colour_table_screen.dart';
import '../steps/steps_screen.dart';
import '../workbench/workbench_screen.dart';
import 'manual_screen.dart';

/// Opens a tab of the kit. The tabs are screens of the same kit: opening
/// one closes the other, so "Retour" always goes back to the kit list. The
/// fiche opens on top of the current tab.
void openKitTab(BuildContext context, int kitId, PrepStep tab, {Kit? kit}) {
  void replace(Widget screen) => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => screen),
    (route) => route.isFirst,
  );
  switch (tab) {
    case PrepStep.fiche:
      if (kit == null) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => KitFormScreen(kit: kit),
        ),
      );
    case PrepStep.sprues:
      replace(PartsScreen(kitId: kitId));
    case PrepStep.notice:
      replace(ManualScreen(kitId: kitId));
    case PrepStep.colours:
      replace(ColourTableScreen(kitId: kitId));
    case PrepStep.steps:
      replace(StepsScreen(kitId: kitId));
    case PrepStep.placements:
      replace(PlacementScreen(kitId: kitId));
    case PrepStep.palette:
      replace(PaletteScreen(kitId: kitId));
    case PrepStep.needs:
      replace(NeedsScreen(kitId: kitId));
  }
}

/// Kit name and its tabs, in preparation order. A kit in the box stash gets
/// a "Préparer la maquette" bar below; a kit in preparation, the next step
/// to do and "Lancer la maquette".
class KitHeader extends ConsumerWidget {
  const KitHeader({super.key, required this.kit, required this.current});

  final Kit kit;

  /// The tab showing.
  final PrepStep current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The ✓ of the steps done show whatever the kit's status.
    final progress = ref.watch(preparationProvider(kit.id));
    final details = [
      kit.manufacturer,
      kit.scale,
      ?ref.watch(activeSchemeNoteProvider(kit.id)),
    ].where((s) => s.isNotEmpty).join(' · ');

    // Underlined tabs, as FilterTabs: the current one in ink, weight 600,
    // with a 3 px bar; the others muted. A ✓ marks the steps done.
    Widget tab(PrepStep step) {
      final isCurrent = step == current;
      final done = progress?.done.contains(step) ?? false;
      final style = context.nuancier;
      return Padding(
        padding: const EdgeInsets.only(left: NuancierMetrics.gapS),
        child: Semantics(
          button: true,
          selected: isCurrent,
          child: InkWell(
            borderRadius: BorderRadius.circular(NuancierMetrics.radius),
            onTap: isCurrent
                ? null
                : () => openKitTab(context, kit.id, step, kit: kit),
            child: SizedBox(
              height: kMinTouchTarget,
              child: Center(
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isCurrent ? style.ink : Colors.transparent,
                        width: NuancierMetrics.underlineWidth,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(NuancierMetrics.gapXs),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${step.number} ${step.label}',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: isCurrent ? style.ink : style.mutedText,
                                fontWeight: isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                        ),
                        if (done) ...[
                          const SizedBox(width: NuancierMetrics.gapXs),
                          Icon(Icons.check, size: 16, color: style.inStock),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final header = Container(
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
                if (details.isNotEmpty)
                  Text(
                    details,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                Text(
                  kit.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          // The tabs keep a quarter of the width for the kit's name and
          // scroll if they do not fit.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.75,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                children: [for (final step in PrepStep.values) tab(step)],
              ),
            ),
          ),
        ],
      ),
    );
    final bar = switch (kit.status) {
      KitStatus.notStarted => _PrepareBar(kitId: kit.id),
      KitStatus.preparing when progress != null => _NextStepBar(
        kit: kit,
        current: current,
        progress: progress,
      ),
      _ => null,
    };
    if (bar == null) return header;
    return Column(mainAxisSize: MainAxisSize.min, children: [header, bar]);
  }
}

/// The thin bar below the tabs.
class _Bar extends StatelessWidget {
  const _Bar({required this.icon, required this.text, required this.actions});

  final IconData icon;
  final Widget text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(child: text),
          for (final action in actions) ...[const SizedBox(width: 12), action],
        ],
      ),
    );
  }
}

/// Shown while the kit is in the box stash: preparing it is Eric's choice
/// (parcours 1, decided on 06/12/2026).
class _PrepareBar extends ConsumerWidget {
  const _PrepareBar({required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Bar(
      icon: Icons.inventory_2_outlined,
      text: const Text(
        'Cette maquette est dans la réserve. Préparez-la quand '
        'vous ouvrez la boîte : notice, couleurs, grappes et étapes.',
        style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
      ),
      actions: [
        SwatchButton(
          label: 'Préparer la maquette',
          onPressed: () => ref
              .read(kitRepositoryProvider)
              .setStatus(kitId, KitStatus.preparing),
        ),
      ],
    );
  }
}

/// While the kit is in preparation: how far it is, the next step and the
/// launch. Launching never waits for a step: Eric decides.
class _NextStepBar extends ConsumerWidget {
  const _NextStepBar({
    required this.kit,
    required this.current,
    required this.progress,
  });

  final Kit kit;
  final PrepStep current;
  final PreparationProgress progress;

  Future<void> _launch(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // The missing colours first, with the offer to buy them; never blocking.
    if (!await showLaunchDialog(context, kit.id)) return;
    await ref
        .read(kitRepositoryProvider)
        .setStatus(kit.id, KitStatus.inProgress);
    messenger.showNotice('Maquette lancée : elle est en cours.');
    await navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => WorkbenchScreen(kitId: kit.id)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = progress.next ?? PrepStep.palette;
    final allDone = progress.next == null;
    final count = '${progress.doneCount} sur ${PrepStep.tracked.length}';
    const style = TextStyle(fontSize: 14, color: AppColors.textSecondary);
    return _Bar(
      icon: Icons.checklist,
      text: Text.rich(
        TextSpan(
          style: style,
          children: [
            TextSpan(
              text: allDone
                  ? 'Préparation faite · '
                  : 'En préparation · $count faites · ',
            ),
            TextSpan(
              text: next == current
                  ? 'Sur cet écran : '
                  : 'Prochaine étape : ${next.label} — ',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.text,
              ),
            ),
            TextSpan(text: next.hint),
          ],
        ),
      ),
      actions: [
        if (allDone && current != PrepStep.palette)
          UnderlineButton(
            label: 'Palette et bilan',
            onPressed: () =>
                openKitTab(context, kit.id, PrepStep.palette, kit: kit),
          ),
        if (allDone)
          SwatchButton(
            label: 'Lancer la maquette',
            onPressed: () => _launch(context, ref),
          )
        else ...[
          UnderlineButton(
            label: 'Lancer la maquette',
            onPressed: () => _launch(context, ref),
          ),
          if (next != current)
            SwatchButton(
              label: 'Continuer',
              onPressed: () => openKitTab(context, kit.id, next, kit: kit),
            ),
        ],
      ],
    );
  }
}
