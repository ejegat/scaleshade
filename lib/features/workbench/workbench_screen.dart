import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Kit, KitStatus;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../kits/kit_form_screen.dart';
import '../kits/kit_repository.dart';
import '../manual/manual_screen.dart';
import '../palette/palette_screen.dart';
import '../palette/scheme.dart';
import 'kit_progress.dart';
import 'painted_parts_view.dart';
import 'planning_view.dart';
import 'session_plan.dart';
import 'session_progress.dart';
import 'session_tasks.dart';
import 'session_tree.dart';
import 'sessions_view.dart';
import 'step_screen.dart';
import 'workbench_providers.dart';

/// Views of the workbench, as tabs under its title.
enum WorkbenchView { planning, bySprue, byColour, list }

/// The workbench of a kit in progress (ergonomics lot 10): it opens on the
/// planning, with the step in progress chosen; the other tabs are the
/// painted parts by sprue, by colour and as a list. Replaces the former
/// resume screen and screen 8.
class WorkbenchScreen extends ConsumerStatefulWidget {
  const WorkbenchScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<WorkbenchScreen> createState() => _WorkbenchScreenState();
}

class _WorkbenchScreenState extends ConsumerState<WorkbenchScreen> {
  /// Always opens on the planning (not remembered per kit); kept while the
  /// workbench stays open, steps included.
  WorkbenchView _view = WorkbenchView.planning;

  /// « Séances » or one of the trees, kept while the workbench stays open.
  PlanningMode _mode = PlanningMode.sessions;

  /// Session chosen; null for the one in progress.
  SessionKey? _session;

  /// What was left at opening: kept in the plan once done (lot 17b).
  final _memory = SessionMemory();

  /// Step chosen in the planning; null for the step in progress.
  int? _chosen;

  /// « Ouvrir l'étape N », with the arrival question; back here, the step
  /// shown last is chosen.
  Future<void> _openStep(int stepId) async {
    final back = await openStep(context, ref, widget.kitId, stepId);
    if (back != null && mounted) setState(() => _chosen = back);
  }

  /// From a tree to a session of the « Séances » view.
  void _openSession(PlanSession session) => setState(() {
    _session = sessionKey(session);
    _mode = PlanningMode.sessions;
  });

  Widget _planning(
    Kit kit,
    SessionProgress sessions, {
    required VoidCallback? onFinishKit,
  }) => switch (_mode) {
    PlanningMode.sessions => SessionsView(
      kitId: kit.id,
      sessions: sessions,
      chosen: _session,
      onChoose: (session) => setState(() => _session = session),
      onOpenStep: _openStep,
      onShowTree: () => setState(() => _mode = PlanningMode.stepTree),
      onPreparation: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ManualScreen(kitId: kit.id)),
      ),
      onFinishKit: onFinishKit,
    ),
    PlanningMode.sessionTree => SessionTree(
      kitId: kit.id,
      sessions: sessions,
      onOpenStep: _openStep,
      onOpenSession: _openSession,
    ),
    PlanningMode.stepTree => PlanningView(
      kitId: kit.id,
      chosenStepId: _chosen,
      onChoose: (id) => setState(() => _chosen = id),
      onOpenStep: _openStep,
      onFinishKit: onFinishKit,
      sessions: sessions,
      onOpenSession: _openSession,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final kits = ref.watch(kitsProvider);
    final kit = kits.value?.where((k) => k.id == widget.kitId).firstOrNull;
    if (kits.hasValue && kit == null) {
      // The kit was deleted from its form: leave its screen too.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final route = ModalRoute.of(context);
        if (context.mounted && route != null && route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      });
      return const Scaffold();
    }
    if (kit == null) return const Scaffold();
    final progress = ref.watch(kitProgressProvider(widget.kitId));
    _memory.see(progress);
    final allDone = progress.steps.isNotEmpty && progress.current == null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              kit: kit,
              progress: progress,
              view: _view,
              onView: (view) => setState(() => _view = view),
              mode: _mode,
              onMode: (mode) => setState(() => _mode = mode),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 16, 32, 20),
                child: progress.steps.isEmpty
                    ? _NoSteps(kitId: widget.kitId)
                    : switch (_view) {
                        WorkbenchView.planning => _planning(
                          kit,
                          SessionProgress(
                            progress,
                            ref.watch(swatchReviewsProvider(widget.kitId)),
                            _memory,
                          ),
                          onFinishKit:
                              allDone && kit.status != KitStatus.finished
                              ? () => ref
                                    .read(kitRepositoryProvider)
                                    .setStatus(kit.id, KitStatus.finished)
                              : null,
                        ),
                        WorkbenchView.bySprue => PaintedPartsView(
                          kitId: widget.kitId,
                          view: PartsView.bySprue,
                        ),
                        WorkbenchView.byColour => PaintedPartsView(
                          kitId: widget.kitId,
                          view: PartsView.byColour,
                        ),
                        WorkbenchView.list => PaintedPartsView(
                          kitId: widget.kitId,
                          view: PartsView.list,
                        ),
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The planning as sessions, as the tree of these sessions or as the
/// assembly tree of the steps (lot 17b).
enum PlanningMode { sessions, sessionTree, stepTree }

/// Back, brand · scale · state, the kit's name, Fiche / Palette /
/// Préparation, the progress line and the view tabs.
class _Header extends ConsumerWidget {
  const _Header({
    required this.kit,
    required this.progress,
    required this.view,
    required this.onView,
    required this.mode,
    required this.onMode,
  });

  final Kit kit;
  final KitProgress progress;
  final WorkbenchView view;
  final ValueChanged<WorkbenchView> onView;

  /// « Séances | Arbre par séance | Arbre par étape », at the right end of the tabs, on the planning.
  final PlanningMode mode;
  final ValueChanged<PlanningMode> onMode;

  /// Lines up with the title, after the back button.
  static const _indent = 60.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = [
      kit.manufacturer,
      kit.scale,
      kit.status.label.toLowerCase(),
      ?ref.watch(activeSchemeNoteProvider(kit.id)),
    ].where((s) => s.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 32, 0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Retour aux maquettes',
              ),
              const SizedBox(width: NuancierMetrics.gapS),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      details,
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
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
              ),
              UnderlineButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => KitFormScreen(kit: kit),
                  ),
                ),
                icon: Icons.edit_outlined,
                label: 'Fiche',
              ),
              const SizedBox(width: NuancierMetrics.gapL),
              UnderlineButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PaletteScreen(kitId: kit.id),
                  ),
                ),
                icon: Icons.palette_outlined,
                label: 'Palette',
              ),
              const SizedBox(width: NuancierMetrics.gapL),
              UnderlineButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ManualScreen(kitId: kit.id),
                  ),
                ),
                icon: Icons.menu_book_outlined,
                label: 'Préparation',
              ),
            ],
          ),
          if (progress.steps.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(left: _indent, top: 2),
              child: Text(
                progressLine(progress),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: _indent,
                top: NuancierMetrics.gapS,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FilterTabs<WorkbenchView>(
                      options: const [
                        FilterOption(WorkbenchView.planning, 'Planning'),
                        FilterOption(WorkbenchView.bySprue, 'Par grappe'),
                        FilterOption(WorkbenchView.byColour, 'Par couleur'),
                        FilterOption(WorkbenchView.list, 'Liste'),
                      ],
                      selected: view,
                      onSelected: onView,
                    ),
                  ),
                  if (view == WorkbenchView.planning) ...[
                    const Text(
                      'Vue',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: NuancierMetrics.gapM),
                    FilterTabs<PlanningMode>(
                      options: const [
                        FilterOption(PlanningMode.sessions, 'Séances'),
                        FilterOption(
                          PlanningMode.sessionTree,
                          'Arbre par séance',
                        ),
                        FilterOption(PlanningMode.stepTree, 'Arbre par étape'),
                      ],
                      selected: mode,
                      onSelected: onMode,
                    ),
                  ],
                ],
              ),
            ),
          ] else
            const SizedBox(height: NuancierMetrics.gapM),
        ],
      ),
    );
  }
}

/// « Étape 1 sur 27 · 0 terminée · 3 couleurs peintes sur 85 », in place
/// of the big figures of the former cards (lot 10).
String progressLine(KitProgress progress) {
  final total = progress.steps.length;
  final done = progress.doneCount;
  final current = progress.current;
  final steps = current == null
      ? (total == 1 ? '1 étape terminée' : '$total étapes terminées')
      : 'Étape ${current.step.number} sur $total · '
            '$done terminée${done > 1 ? 's' : ''}';
  final placed = progress.placedCount;
  final painted = progress.paintedCount;
  final colours = placed == 0
      ? 'aucune couleur posée'
      : '$painted couleur${painted > 1 ? 's' : ''} '
            'peinte${painted > 1 ? 's' : ''} sur $placed';
  return '$steps · $colours';
}

/// Shown when the manual has no step yet.
class _NoSteps extends StatelessWidget {
  const _NoSteps({required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pas encore d’étapes : importez la notice et découpez ses étapes '
            'pour suivre l’assemblage.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: NuancierMetrics.gapL),
          SwatchButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ManualScreen(kitId: kitId),
              ),
            ),
            label: 'Ouvrir la notice',
          ),
        ],
      ),
    );
  }
}
