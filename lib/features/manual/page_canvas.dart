import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import 'annotations.dart';

/// Annotation tools of the manual screen.
enum DrawTool { pen, highlighter, eraser }

/// A manual page that can be zoomed with two fingers and annotated with the
/// stylus (or a finger when [fingerDraws] is on).
///
/// The layer is drawn over the page image, which is never modified.
class PageCanvas extends StatefulWidget {
  const PageCanvas({
    super.key,
    required this.page,
    required this.store,
    required this.strokes,
    required this.onStrokesChanged,
    required this.tool,
    required this.color,
    required this.showLayer,
    required this.fingerDraws,
  });

  final ManualPage page;
  final PhotoStore store;
  final List<Stroke> strokes;

  /// Called once per finished stroke or erasing gesture.
  final ValueChanged<List<Stroke>> onStrokesChanged;
  final DrawTool tool;
  final Color color;
  final bool showLayer;
  final bool fingerDraws;

  @override
  State<PageCanvas> createState() => _PageCanvasState();
}

class _PageCanvasState extends State<PageCanvas> {
  /// Pointer currently drawing or erasing; null when idle.
  int? _pointer;
  bool _erasing = false;

  /// Stroke being drawn, or strokes being erased, before they are committed.
  Stroke? _current;
  List<Stroke>? _erased;

  /// A page with an unknown size is shown as A4 portrait.
  double get _aspectRatio {
    final w = widget.page.imageWidth;
    final h = widget.page.imageHeight;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  bool _draws(PointerDownEvent event) => switch (event.kind) {
    PointerDeviceKind.stylus ||
    PointerDeviceKind.invertedStylus ||
    PointerDeviceKind.mouse => true,
    PointerDeviceKind.touch => widget.fingerDraws,
    _ => false,
  };

  Offset _fraction(Offset local, Size size) => Offset(
    (local.dx / size.width).clamp(0.0, 1.0),
    (local.dy / size.height).clamp(0.0, 1.0),
  );

  void _down(PointerDownEvent event, Size size) {
    if (!widget.showLayer || _pointer != null || !_draws(event)) return;
    final point = _fraction(event.localPosition, size);
    setState(() {
      _pointer = event.pointer;
      // The eraser end of the stylus erases whatever tool is selected.
      _erasing =
          widget.tool == DrawTool.eraser ||
          event.kind == PointerDeviceKind.invertedStylus;
      if (_erasing) {
        _erased = _erase(widget.strokes, point);
      } else {
        final highlighter = widget.tool == DrawTool.highlighter;
        _current = Stroke(
          tool: highlighter ? StrokeTool.highlighter : StrokeTool.pen,
          color: highlighter
              ? widget.color.withValues(alpha: 0.35).toARGB32()
              : widget.color.toARGB32(),
          width: highlighter ? 0.018 : 0.003,
          points: [point],
        );
      }
    });
  }

  List<Stroke> _erase(List<Stroke> strokes, Offset point) =>
      eraseAt(strokes, point, 0.012, aspectRatio: _aspectRatio);

  void _move(PointerMoveEvent event, Size size) {
    if (event.pointer != _pointer) return;
    final point = _fraction(event.localPosition, size);
    setState(() {
      if (_erasing) {
        _erased = _erase(_erased ?? widget.strokes, point);
      } else if (_current case final stroke?) {
        // Skip points closer than ~1 px to keep strokes light.
        if ((stroke.points.last - point).distance > 0.0005) {
          _current = stroke.withPoint(point);
        }
      }
    });
  }

  void _up(PointerEvent event) {
    if (event.pointer != _pointer) return;
    final current = _current;
    final erased = _erased;
    setState(() {
      _pointer = null;
      _current = null;
      _erased = null;
    });
    if (_erasing) {
      if (erased != null && erased.length != widget.strokes.length) {
        widget.onStrokesChanged(erased);
      }
    } else if (current != null) {
      widget.onStrokesChanged([...widget.strokes, current]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final drawing = _pointer != null;
    final shown = [...(_erased ?? widget.strokes), ?_current];
    return LayoutBuilder(
      builder: (context, constraints) {
        // Largest page size that fits, keeping the page proportions.
        var width = constraints.maxWidth;
        var height = width / _aspectRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * _aspectRatio;
        }
        final size = Size(width, height);
        return InteractiveViewer(
          maxScale: 6,
          // Two fingers zoom and pan; no panning while a stroke is drawn.
          panEnabled: !drawing,
          scaleEnabled: !drawing,
          child: Center(
            child: SizedBox.fromSize(
              size: size,
              child: Listener(
                onPointerDown: (e) => _down(e, size),
                onPointerMove: (e) => _move(e, size),
                onPointerUp: _up,
                onPointerCancel: _up,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(
                      widget.store.fileOf(widget.page.imagePath),
                      fit: BoxFit.fill,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Colors.white,
                        child: Center(child: Icon(Icons.broken_image_outlined)),
                      ),
                    ),
                    if (widget.showLayer)
                      RepaintBoundary(
                        child: CustomPaint(painter: StrokesPainter(shown)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
