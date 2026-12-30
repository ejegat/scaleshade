/// A tool of the guided entry (« Outil », lot 16): its state (what is typed,
/// chosen, waiting for a new point), its panel and what a touch on the page
/// does. The screen keeps the step, the page and the tool at work.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'step_view.dart';

/// The screen, as its tools see it.
abstract interface class PlacementHost {
  WidgetRef get ref;
  BuildContext get context;
  bool get mounted;

  /// What the screen shows of the current step; null without a step.
  StepView? get view;

  /// Changes a tool's state and redraws the screen.
  void update(VoidCallback change);

  void snack(String text, {VoidCallback? onUndo});

  /// Goes to that page of that step.
  void showStep(int stepId, int pageId);

  /// Nothing waits for a new point any more, whatever the tool.
  void stopMoving();
}

abstract class PlacementTool {
  PlacementTool(this.host);

  final PlacementHost host;

  WidgetRef get ref => host.ref;
  BuildContext get context => host.context;
  bool get mounted => host.mounted;
  StepView? get view => host.view;
  void update(VoidCallback change) => host.update(change);
  void snack(String text, {VoidCallback? onUndo}) =>
      host.snack(text, onUndo: onUndo);
  void stopMoving() => host.stopMoving();

  /// Name of its tab.
  String get label;

  IconData get hintIcon => Icons.touch_app_outlined;

  /// What to do next on the page, one line.
  String hint(StepView view);

  /// Its part of the panel, under the tabs.
  Widget panel(StepView view);

  /// The page touched with this tool.
  Future<void> tapPage(StepView view, Offset point);

  /// « Touchez le nouvel emplacement… » while something of this tool waits
  /// for its new point after « Déplacer »; null otherwise.
  String? movingHint(StepView view) => null;

  /// The page touched while [movingHint] shows: the new point.
  Future<void> moveTo(Offset point) async {}

  /// Gives up the move.
  void cancelMove() {}

  /// Another step: the number typed goes.
  void clearTyped() {}
}
