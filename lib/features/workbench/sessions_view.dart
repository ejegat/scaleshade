/// The planning as sessions (ergonomics lot 17b, docs/specs_seances.md §6):
/// the sessions on the left, the one chosen on the right (`session_panel`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../palette/scheme.dart';
import '../placements/placement_summary.dart' show frenchList;
import '../steps/step_links.dart';
import 'ahead_panel.dart' show assemblyIcon;
import 'decal_sessions.dart';
import 'session_panel.dart';
import 'session_plan.dart';
import 'session_progress.dart';

/// Swatches drawn on a line of the list; more: « +N ».
const _swatchesShown = 5;

/// A line of the list: a session of the plan, or « Décalques ».
typedef SessionKey = ({bool assembly, int number});

/// The line « Décalques ».
const SessionKey decalsKey = (assembly: false, number: 0);

SessionKey sessionKey(PlanSession session) =>
    (assembly: session is AssemblySession, number: session.number);

class SessionsView extends ConsumerStatefulWidget {
  const SessionsView({
    super.key,
    required this.kitId,
    required this.sessions,
    required this.chosen,
    required this.onChoose,
    required this.onOpenStep,
    required this.onShowTree,
    required this.onPreparation,
    this.onFinishKit,
  });

  final int kitId;
  final SessionProgress sessions;

  /// Session chosen; null for the one in progress. Kept by the workbench.
  final SessionKey? chosen;
  final ValueChanged<SessionKey> onChoose;
  final void Function(int stepId) onOpenStep;
  final VoidCallback onShowTree;
  final VoidCallback onPreparation;

  /// « Marquer la maquette terminée », once every step is finished.
  final VoidCallback? onFinishKit;

  @override
  ConsumerState<SessionsView> createState() => _SessionsViewState();
}

class _SessionsViewState extends ConsumerState<SessionsView> {
  /// The session in progress at opening: finishing it does not change the
  /// panel under Eric's finger, « Passer à… » does.
  SessionKey? _opened;

  @override
  Widget build(BuildContext context) {
    final kitId = widget.kitId;
    final sessions = widget.sessions;
    // Half-loaded data would choose the wrong session.
    if (ref.watch(resolvedPlacementsProvider(kitId)) == null ||
        ref.watch(resolvedMarksProvider(kitId)) == null ||
        !ref.watch(stepLinksProvider(kitId)).hasValue) {
      return const SizedBox();
    }
    final plan = sessions.plan;
    final decals = ref.watch(decalSessionsProvider(kitId));
    final decalsLeft = decals.any((s) => !s.finished);
    final current = switch (sessions.current) {
      final session? => sessionKey(session),
      null when decalsLeft => decalsKey,
      null => null,
    };
    final keys = [
      for (final s in plan.sessions) sessionKey(s),
      if (decals.isNotEmpty) decalsKey,
    ];
    _opened ??= current ?? keys.lastOrNull;
    final chosen = [
      widget.chosen,
      _opened,
      current,
      keys.lastOrNull,
    ].where(keys.contains).firstOrNull;
    final chosenSession = plan.sessions
        .where((s) => sessionKey(s) == chosen)
        .firstOrNull;

    final loop = [for (final id in plan.loop) sessions.progress.numberOf(id)];
    final unchecked = sessions.progress.steps.every(
      (s) => !s.zones.any((z) => z.isVerified),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loop.isNotEmpty)
          _Notice(
            text:
                'Les étapes ${frenchList([for (final n in loop) '$n'])} '
                's’attendent l’une l’autre.',
            action: 'Voir l’arbre',
            onAction: widget.onShowTree,
          )
        else if (unchecked)
          _Notice(
            text:
                'Aucune étape vérifiée : des pièces ou des couleurs peuvent '
                'manquer dans ce plan.',
            action: 'Ouvrir la préparation',
            onAction: widget.onPreparation,
          ),
        Expanded(
          child: chosen == null
              ? _AllDone(onFinishKit: widget.onFinishKit)
              : LayoutBuilder(
                  builder: (context, constraints) => Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: constraints.maxWidth < 900 ? 280 : 372,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListView(
                            key: const Key('sessions-list'),
                            children: [
                              for (final s in plan.sessions)
                                _line(s, sessionKey(s) == chosen),
                              if (decals.isNotEmpty)
                                _SessionTile(
                                  key: const Key('session-decals'),
                                  icon: Icons.diamond_outlined,
                                  title: 'Décalques',
                                  state: decalsLeft
                                      ? current == decalsKey
                                            ? 'en cours'
                                            : ''
                                      : 'terminé',
                                  summary: _decalsSummary(decals),
                                  selected: chosen == decalsKey,
                                  onTap: () => widget.onChoose(decalsKey),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: NuancierMetrics.gapL),
                      Expanded(
                        child: SessionPanel(
                          // Another session starts at its top.
                          key: ValueKey(chosen),
                          kitId: kitId,
                          sessions: sessions,
                          session: chosenSession,
                          onOpenStep: widget.onOpenStep,
                          onFinishKit: widget.onFinishKit,
                          next: current == null || current == chosen
                              ? null
                              : (
                                  title: switch (sessions.current) {
                                    final s? => sessions.title(s),
                                    null => 'Décalques',
                                  },
                                  onOpen: () => widget.onChoose(current),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _line(PlanSession session, bool selected) {
    final sessions = widget.sessions;
    final finished = sessions.isFinished(session);
    final running = session == sessions.current;
    final title = sessions.title(session);
    void choose() => widget.onChoose(sessionKey(session));
    final key = Key(
      'session-${session is AssemblySession ? 'M' : 'P'}${session.number}',
    );
    switch (session) {
      case AssemblySession():
        return _SessionTile(
          key: key,
          icon: assemblyIcon,
          title: title,
          state: finished
              ? 'terminé'
              : running
              ? 'en cours'
              : '',
          summary: stepsText(session.steps.map(sessions.progress.numberOf)),
          selected: selected,
          onTap: choose,
        );
      case PaintingSession():
        final swatches = sessions.swatchesOf(session);
        final toBuy = sessions.toBuy(session).length;
        return _SessionTile(
          key: key,
          icon: Icons.brush_outlined,
          title: title,
          state: finished
              ? 'terminée'
              : [
                  if (running) 'en cours',
                  if (toBuy > 0) '$toBuy à acheter',
                ].join(' · '),
          swatches: [for (final id in swatches) sessions.reviews[id]?.color],
          summary:
              '${swatches.length} couleur${swatches.length > 1 ? 's' : ''}, '
              '${paintsText(sessions.paintsOf(session))}',
          selected: selected,
          onTap: choose,
        );
    }
  }

  static String _decalsSummary(List<DecalSession> sessions) {
    final done = sessions.fold(0, (n, s) => n + s.done);
    final total = sessions.fold(0, (n, s) => n + s.total);
    return '${sessions.length} séance${sessions.length > 1 ? 's' : ''}, '
        '$done / $total posés';
  }
}

/// « Montage 2 », what it holds and its state; the one chosen has the
/// orange line of the navigation rail.
class _SessionTile extends StatelessWidget {
  const _SessionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.state,
    required this.summary,
    required this.selected,
    required this.onTap,
    this.swatches = const [],
  });

  final IconData icon;
  final String title;
  final String state;
  final String summary;
  final bool selected;
  final VoidCallback onTap;

  /// Colours painted in the session; null for an unknown shade.
  final List<int?> swatches;

  @override
  Widget build(BuildContext context) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    final more = swatches.length - _swatchesShown;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.fromLTRB(17, 12, 16, 12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.background.withValues(alpha: 0.5)
                : AppColors.surface,
            border: Border(
              left: BorderSide(
                color: selected ? AppColors.accent : Colors.transparent,
                width: 3,
              ),
              bottom: const BorderSide(color: AppColors.borderLight),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 24, color: AppColors.text),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontFamily: AppFonts.title,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: NuancierMetrics.gapS),
                        Text(
                          state,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        for (final color in swatches.take(_swatchesShown))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: ColourSquare(color, width: 18, height: 18),
                          ),
                        if (more > 0) Text('+$more ', style: secondary),
                        if (swatches.isNotEmpty) const SizedBox(width: 2),
                        Expanded(child: Text(summary, style: secondary)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line above the plan, with what to do about it.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.action,
    required this.onAction,
  });

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
    child: Row(
      children: [
        const Icon(Icons.info_outline, size: 18),
        const SizedBox(width: NuancierMetrics.gapS),
        Flexible(child: Text(text)),
        const SizedBox(width: NuancierMetrics.gapS),
        UnderlineButton(label: action, onPressed: onAction),
      ],
    ),
  );
}

/// Nothing left at opening.
class _AllDone extends StatelessWidget {
  const _AllDone({this.onFinishKit});

  final VoidCallback? onFinishKit;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Tout est monté et peint.',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (onFinishKit case final finish?) ...[
          const SizedBox(height: NuancierMetrics.gapL),
          SwatchButton(
            onPressed: finish,
            icon: Icons.emoji_events_outlined,
            label: 'Marquer la maquette terminée',
          ),
        ],
      ],
    ),
  );
}
