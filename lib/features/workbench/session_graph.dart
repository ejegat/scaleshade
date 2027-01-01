/// The plan of sessions as a tree (ergonomics lot 17b-2): a column per
/// session, a node per step or colour, and what each holds back. Computed
/// from [SessionProgress], nothing stored.
library;

import 'session_plan.dart';
import 'session_progress.dart';

/// A step to assemble, or a colour to paint in one session.
sealed class SessionNode {
  const SessionNode(this.session);

  final PlanSession session;
}

class StepNode extends SessionNode {
  const StepNode(super.session, this.stepId);

  final int stepId;

  @override
  bool operator ==(Object other) => other is StepNode && other.stepId == stepId;
  @override
  int get hashCode => stepId.hashCode;
}

class ColourNode extends SessionNode {
  const ColourNode(super.session, this.swatchId, this.paints);

  final int swatchId;

  /// What is painted with it in the session, due and ahead.
  final List<PlanPaint> paints;

  /// The same colour in the same session, whatever is left of it.
  @override
  bool operator ==(Object other) =>
      other is ColourNode &&
      other.swatchId == swatchId &&
      other.session.number == session.number;
  @override
  int get hashCode => Object.hash(swatchId, session.number);
}

/// [to] waits for [from].
typedef SessionLink = ({SessionNode from, SessionNode to});

class SessionGraph {
  SessionGraph(SessionProgress sessions)
    : columns = [
        for (final s in sessions.plan.sessions)
          (
            session: s,
            nodes: switch (s) {
              AssemblySession() => [for (final id in s.steps) StepNode(s, id)],
              PaintingSession() => [
                for (final id in sessions.swatchesOf(s))
                  ColourNode(s, id, [
                    for (final p in sessions.paintsOf(s))
                      if (p.swatchId == id) p,
                  ]),
              ],
            },
          ),
      ] {
    final steps = {
      for (final c in columns)
        for (final n in c.nodes.whereType<StepNode>()) n.stepId: n,
    };
    final found = <SessionLink>{};

    /// Steps already linked through a colour: « 1 → alu → 2 ».
    final throughPaint = <(int, int)>{};
    for (final c in columns) {
      for (final n in c.nodes.whereType<ColourNode>()) {
        for (final p in n.paints) {
          for (final id in p.waitsFor) {
            if (steps[id] case final step?) found.add((from: step, to: n));
            for (final held in p.blocks) {
              throughPaint.add((id, held));
            }
          }
          for (final id in p.blocks) {
            if (steps[id] case final step?) found.add((from: n, to: step));
          }
        }
      }
    }
    for (final step in steps.values) {
      for (final id in sessions.progress.rightBefore(step.stepId)) {
        if (steps[id] case final before?
            when !throughPaint.contains((id, step.stepId))) {
          found.add((from: before, to: step));
        }
      }
    }
    links = found.toList();
  }

  final List<({PlanSession session, List<SessionNode> nodes})> columns;
  late final List<SessionLink> links;

  /// What [node] waits for, and what it holds back.
  List<SessionNode> before(SessionNode node) => [
    for (final l in links)
      if (l.to == node) l.from,
  ];
  List<SessionNode> after(SessionNode node) => [
    for (final l in links)
      if (l.from == node) l.to,
  ];
}
