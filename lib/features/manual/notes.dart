/// Eric's notes on a step (ergonomics lot 4): the stylus writes on the step
/// view, in the manual page's annotation layer (see annotations.dart).
///
/// Shared by the placement screen (tool "Notes") and the workbench step.
library;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage;
import '../../core/theme/app_colors.dart';
import '../../core/widgets/zoom_scope.dart';
import 'annotations.dart';
import 'manual_repository.dart';

/// Note tools of the vertical bar.
enum NoteTool { pen, highlighter, eraser }

/// Pen colours of the notes.
const notePenColors = [
  Color(0xFFD32F2F),
  Color(0xFFC4561F),
  Color(0xFFF2C200),
  Color(0xFF2E7D32),
  Color(0xFF1E5BB8),
  Color(0xFF1E2124),
];

/// What the stylus does on the page while notes are being written.
@immutable
class NotesInput {
  const NotesInput({
    required this.tool,
    required this.color,
    required this.onChanged,
  });

  final NoteTool tool;
  final Color color;

  /// Called once per finished stroke or erasing gesture, with the page's
  /// new strokes.
  final ValueChanged<List<Stroke>> onChanged;
}

/// Notes of the pages being edited, with their undo history; each change is
/// saved at once in the page's annotation layer.
class NotesEditor {
  NotesEditor(this._repo);

  final ManualRepository _repo;
  final _pages = <int, _EditedPage>{};

  /// Strokes of [page]: the ones being edited, unless the page changed
  /// elsewhere meanwhile (new image after cropping, layer cleared).
  List<Stroke> strokesOf(ManualPage page) {
    final edited = _pages[page.id];
    if (edited != null &&
        edited.imagePath == page.imagePath &&
        edited.known.contains(page.annotations)) {
      return edited.strokes;
    }
    final strokes = decodeStrokes(page.annotations);
    _pages[page.id] = _EditedPage(page.imagePath, page.annotations, strokes);
    return strokes;
  }

  bool canUndo(ManualPage page) => _pages[page.id]?.history.isNotEmpty ?? false;

  /// Replaces the strokes of [page] and saves them.
  void set(ManualPage page, List<Stroke> strokes) {
    final edited = _pages[page.id];
    if (edited == null) return;
    edited.history.add(edited.strokes);
    _apply(page, edited, strokes);
  }

  /// Takes back the last change of [page].
  void undo(ManualPage page) {
    final edited = _pages[page.id];
    if (edited == null || edited.history.isEmpty) return;
    _apply(page, edited, edited.history.removeLast());
  }

  void _apply(ManualPage page, _EditedPage edited, List<Stroke> strokes) {
    final json = encodeStrokes(strokes);
    edited
      ..strokes = strokes
      // The database echoes this layer back a moment later: still ours.
      ..known.add(json);
    _repo.saveAnnotations(page.id, json);
  }
}

class _EditedPage {
  _EditedPage(this.imagePath, String? json, this.strokes) : known = {json};

  final String imagePath;

  /// Layers this editor read or wrote for the page.
  final Set<String?> known;
  List<Stroke> strokes;
  final history = <List<Stroke>>[];
}

/// The notes of a whole page, drawn at a fixed width on screen; with
/// [input], the stylus (or a mouse) writes or erases, the finger is left to
/// the zoom. Must cover the whole page: points are fractions of it. Inside
/// a [ZoomableView], which it locks while a stroke is drawn.
class NotesLayer extends StatefulWidget {
  const NotesLayer({super.key, required this.strokes, this.input});

  final List<Stroke> strokes;
  final NotesInput? input;

  @override
  State<NotesLayer> createState() => _NotesLayerState();
}

class _NotesLayerState extends State<NotesLayer> {
  /// Eraser radius on screen, in logical pixels.
  static const double _eraserRadius = 12;

  int? _pointer;
  bool _erasing = false;
  Stroke? _current;
  List<Stroke>? _erased;

  /// Zoom of the view at the last build.
  double _zoom = 1;

  static bool _writes(PointerDeviceKind kind) => switch (kind) {
    PointerDeviceKind.stylus ||
    PointerDeviceKind.invertedStylus ||
    PointerDeviceKind.mouse => true,
    _ => false,
  };

  Offset _fraction(Offset local, Size size) => Offset(
    (local.dx / size.width).clamp(0.0, 1.0),
    (local.dy / size.height).clamp(0.0, 1.0),
  );

  List<Stroke> _erase(List<Stroke> strokes, Offset point, Size size) {
    // Sizes on screen, turned into fractions of the page width.
    final perPixel = 1 / (_zoom * size.width);
    return eraseAt(
      strokes,
      point,
      _eraserRadius * perPixel,
      aspectRatio: size.width / size.height,
      widthOf: (s) => screenWidthOf(s.tool) * perPixel,
    );
  }

  void _down(PointerDownEvent event, Size size) {
    final input = widget.input;
    if (input == null || _pointer != null || !_writes(event.kind)) return;
    final point = _fraction(event.localPosition, size);
    setState(() {
      _pointer = event.pointer;
      // The eraser end of the stylus erases whatever tool is selected.
      _erasing =
          input.tool == NoteTool.eraser ||
          event.kind == PointerDeviceKind.invertedStylus;
      if (_erasing) {
        _erased = _erase(widget.strokes, point, size);
      } else {
        final highlighter = input.tool == NoteTool.highlighter;
        _current = Stroke(
          tool: highlighter ? StrokeTool.highlighter : StrokeTool.pen,
          color: highlighter
              ? input.color.withValues(alpha: 0.35).toARGB32()
              : input.color.toARGB32(),
          // Widths of the manual tab, kept in the JSON (not drawn).
          width: highlighter ? 0.018 : 0.003,
          points: [point],
        );
      }
    });
    // No panning or zooming while the stylus writes.
    ZoomScope.holdOf(context, true);
  }

  void _move(PointerMoveEvent event, Size size) {
    if (event.pointer != _pointer) return;
    final point = _fraction(event.localPosition, size);
    setState(() {
      if (_erasing) {
        _erased = _erase(_erased ?? widget.strokes, point, size);
      } else if (_current case final stroke?) {
        // Skip points closer than ~1 px on screen to keep strokes light.
        final pixel = 1 / (_zoom * size.width);
        if ((stroke.points.last - point).distance > pixel) {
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
    ZoomScope.holdOf(context, false);
    final onChanged = widget.input?.onChanged;
    if (onChanged == null) return;
    if (_erasing) {
      if (erased != null && erased.length != widget.strokes.length) {
        onChanged(erased);
      }
    } else if (current != null) {
      onChanged([...widget.strokes, current]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = [...(_erased ?? widget.strokes), ?_current];
    final zoom = _zoom = ZoomScope.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final paint = RepaintBoundary(
          child: CustomPaint(
            size: size,
            painter: StrokesPainter(shown, zoom: zoom),
          ),
        );
        if (widget.input == null) return IgnorePointer(child: paint);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e, size),
          onPointerMove: (e) => _move(e, size),
          onPointerUp: _up,
          onPointerCancel: _up,
          child: paint,
        );
      },
    );
  }
}

/// The note tools, as a small vertical bar laid on the page (top left):
/// pen, highlighter, eraser, colours, undo.
class NotesToolbar extends StatelessWidget {
  const NotesToolbar({
    super.key,
    required this.tool,
    required this.color,
    required this.onTool,
    required this.onColor,
    required this.onUndo,
  });

  final NoteTool tool;
  final Color color;
  final ValueChanged<NoteTool> onTool;
  final ValueChanged<Color> onColor;

  /// Null when there is nothing to undo.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    Widget divider() => Container(
      width: 40,
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: AppColors.borderLight,
    );
    return Semantics(
      container: true,
      label: 'Outils de notes',
      child: Container(
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (value, label) in const [
                (NoteTool.pen, 'Stylo'),
                (NoteTool.highlighter, 'Surlig.'),
                (NoteTool.eraser, 'Gomme'),
              ])
                _BarButton(
                  label: label,
                  selected: tool == value,
                  onTap: () => onTool(value),
                ),
              divider(),
              for (final c in notePenColors)
                Semantics(
                  button: true,
                  selected: c == color && tool != NoteTool.eraser,
                  label: 'Couleur du stylo',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onColor(c),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 2,
                          ),
                          boxShadow: c == color && tool != NoteTool.eraser
                              ? const [
                                  BoxShadow(
                                    color: AppColors.text,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              divider(),
              _BarButton(label: 'Annuler', action: true, onTap: onUndo),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tool of the notes bar (underlined in ink when selected), or its undo
/// action (always underlined, muted when disabled).
class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.action = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool action;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final underline = selected ? 3.0 : (action ? 2.0 : 0.0);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 56,
          height: 44,
          child: Center(
            child: Container(
              padding: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                border: underline == 0
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: enabled
                              ? AppColors.text
                              : AppColors.textSecondary,
                          width: underline,
                        ),
                      ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected || (action && enabled)
                      ? AppColors.text
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
