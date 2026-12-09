import 'package:material_ui/material_ui.dart';

/// Gives the current zoom of a [ZoomableView] to the widgets drawn inside
/// it, so they can keep a fixed size on screen (placed swatches, stroke
/// width of notes): draw at `1 / ZoomScope.of(context)`.
class ZoomScope extends InheritedNotifier<TransformationController> {
  const ZoomScope({
    super.key,
    required TransformationController controller,
    this.hold,
    required super.child,
  }) : super(notifier: controller);

  /// Locks (true) or frees (false) panning and zooming; null when there is
  /// nothing to lock.
  final ValueChanged<bool>? hold;

  /// Locks panning and zooming while a note is drawn (true), frees them
  /// afterwards (false). Does nothing outside a [ZoomScope].
  static void holdOf(BuildContext context, bool held) =>
      context.getInheritedWidgetOfExactType<ZoomScope>()?.hold?.call(held);

  /// Current zoom (1 when not zoomed). Widgets calling this rebuild when the
  /// zoom changes; 1 outside a [ZoomScope].
  static double of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ZoomScope>();
    return scope?.notifier?.value.getMaxScaleOnAxis() ?? 1;
  }
}

/// An [InteractiveViewer] (two fingers zoom and pan) whose zoom is readable
/// below it with [ZoomScope.of].
class ZoomableView extends StatefulWidget {
  const ZoomableView({super.key, required this.child, this.maxScale = 5});

  final Widget child;
  final double maxScale;

  @override
  State<ZoomableView> createState() => _ZoomableViewState();
}

class _ZoomableViewState extends State<ZoomableView> {
  final _controller = TransformationController();

  /// True while a note is drawn ([ZoomScope.holdOf]).
  bool _held = false;

  void _hold(bool held) {
    if (held != _held && mounted) setState(() => _held = held);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _controller,
      maxScale: widget.maxScale,
      panEnabled: !_held,
      scaleEnabled: !_held,
      child: ZoomScope(
        controller: _controller,
        hold: _hold,
        child: widget.child,
      ),
    );
  }
}
