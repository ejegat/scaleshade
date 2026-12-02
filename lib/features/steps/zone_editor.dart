import 'dart:math';

import 'package:material_ui/material_ui.dart';

// Only these: the database's Paint class would hide Flutter's Paint.
import '../../core/database/app_database.dart' show ManualPage, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import 'step_repository.dart';

/// Tools of the step cutting screen.
enum StepTool { draw, merge, cut }

/// A zone shown on the page with its step number.
typedef NumberedZone = ({StepZone zone, int number});

/// What the current drag gesture does.
enum _Drag { none, newZone, move, resize, cut }

/// A manual page with its step zones, edited with a finger or the stylus:
/// draw a zone, tap to select, drag a selected zone or its corners, merge
/// with another step, or cut with a line.
class ZoneEditor extends StatefulWidget {
  const ZoneEditor({
    super.key,
    required this.page,
    required this.store,
    required this.zones,
    required this.selectedZoneId,
    required this.tool,
    required this.onSelect,
    required this.onCreate,
    required this.onChange,
    required this.onMerge,
    required this.onCut,
    required this.onHint,
  });

  final ManualPage page;
  final PhotoStore store;
  final List<NumberedZone> zones;
  final int? selectedZoneId;
  final StepTool tool;
  final ValueChanged<StepZone?> onSelect;
  final ValueChanged<ZoneRect> onCreate;
  final void Function(StepZone zone, ZoneRect rect) onChange;

  /// Merge tool: another step's zone was tapped while one is selected.
  final ValueChanged<StepZone> onMerge;
  final void Function(
    StepZone zone, {
    required bool horizontal,
    required double at,
  })
  onCut;

  /// Short message when a gesture could not be used.
  final ValueChanged<String> onHint;

  @override
  State<ZoneEditor> createState() => _ZoneEditorState();
}

class _ZoneEditorState extends State<ZoneEditor> {
  _Drag _drag = _Drag.none;
  Offset _start = Offset.zero;
  Offset _current = Offset.zero;
  Rect? _original;

  /// Corner being dragged when resizing (each 0 or 1: left/right, top/bottom).
  ({int x, int y}) _corner = (x: 0, y: 0);

  /// Smallest zone side, as a fraction of the page.
  static const _minSide = 0.02;

  double get _aspectRatio {
    final w = widget.page.imageWidth;
    final h = widget.page.imageHeight;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  StepZone? get _selected => widget.zones
      .map((z) => z.zone)
      .where((z) => z.id == widget.selectedZoneId)
      .firstOrNull;

  static Rect _rectOf(StepZone z) =>
      Rect.fromLTWH(z.left, z.top, z.width, z.height);

  Offset _fraction(Offset local, Size size) => Offset(
    (local.dx / size.width).clamp(0.0, 1.0),
    (local.dy / size.height).clamp(0.0, 1.0),
  );

  /// Smallest zone under [point], so a zone inside another stays reachable.
  StepZone? _zoneAt(Offset point) {
    StepZone? best;
    for (final (:zone, number: _) in widget.zones) {
      if (!_rectOf(zone).contains(point)) continue;
      if (best == null || zone.width * zone.height < best.width * best.height) {
        best = zone;
      }
    }
    return best;
  }

  void _tap(TapUpDetails details, Size size) {
    final hit = _zoneAt(_fraction(details.localPosition, size));
    final selected = _selected;
    if (widget.tool == StepTool.merge &&
        selected != null &&
        hit != null &&
        hit.stepId != selected.stepId) {
      widget.onMerge(hit);
    } else {
      widget.onSelect(hit);
    }
  }

  void _panStart(DragStartDetails details, Size size) {
    final local = details.localPosition;
    _start = _current = _fraction(local, size);
    _drag = _Drag.none;
    final selected = _selected;
    if (selected != null && widget.tool != StepTool.cut) {
      final rect = _rectOf(selected);
      for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        final corner = Offset(
          (x == 0 ? rect.left : rect.right) * size.width,
          (y == 0 ? rect.top : rect.bottom) * size.height,
        );
        if ((corner - local).distance <= 32) {
          _drag = _Drag.resize;
          _corner = (x: x, y: y);
        }
      }
      if (_drag == _Drag.none && rect.contains(_start)) _drag = _Drag.move;
      _original = rect;
    }
    if (_drag == _Drag.none) {
      if (widget.tool == StepTool.cut && selected != null) {
        _drag = _Drag.cut;
      } else if (widget.tool == StepTool.draw) {
        _drag = _Drag.newZone;
      }
    }
    setState(() {});
  }

  void _panUpdate(DragUpdateDetails details, Size size) {
    if (_drag == _Drag.none) return;
    setState(() => _current = _fraction(details.localPosition, size));
  }

  /// Rectangle shown while dragging, as fractions of the page.
  Rect? get _preview {
    final original = _original;
    switch (_drag) {
      case _Drag.newZone:
        return Rect.fromPoints(_start, _current);
      case _Drag.move when original != null:
        final dx = (_current.dx - _start.dx).clamp(
          -original.left,
          1 - original.right,
        );
        final dy = (_current.dy - _start.dy).clamp(
          -original.top,
          1 - original.bottom,
        );
        return original.shift(Offset(dx, dy));
      case _Drag.resize when original != null:
        var l = original.left, t = original.top;
        var r = original.right, b = original.bottom;
        if (_corner.x == 0) {
          l = min(_current.dx, r - _minSide);
        } else {
          r = max(_current.dx, l + _minSide);
        }
        if (_corner.y == 0) {
          t = min(_current.dy, b - _minSide);
        } else {
          b = max(_current.dy, t + _minSide);
        }
        return Rect.fromLTRB(l, t, r, b);
      default:
        return null;
    }
  }

  void _panEnd(Size size) {
    final preview = _preview;
    final selected = _selected;
    switch (_drag) {
      case _Drag.newZone when preview != null:
        if (preview.width >= 0.03 && preview.height >= _minSide) {
          widget.onCreate(_zoneRect(preview));
        }
      case _Drag.move || _Drag.resize when preview != null && selected != null:
        widget.onChange(selected, _zoneRect(preview));
      case _Drag.cut when selected != null:
        _cut(selected, size);
      default:
        break;
    }
    setState(() {
      _drag = _Drag.none;
      _original = null;
    });
  }

  void _cut(StepZone zone, Size size) {
    final dxPx = (_current.dx - _start.dx).abs() * size.width;
    final dyPx = (_current.dy - _start.dy).abs() * size.height;
    final horizontal = dxPx >= dyPx;
    final at = horizontal
        ? (_start.dy + _current.dy) / 2
        : (_start.dx + _current.dx) / 2;
    final rect = _rectOf(zone);
    final low = horizontal ? rect.top : rect.left;
    final high = horizontal ? rect.bottom : rect.right;
    if (at <= low + _minSide || at >= high - _minSide) {
      widget.onHint('Tracez le trait à travers la zone sélectionnée.');
      return;
    }
    widget.onCut(zone, horizontal: horizontal, at: at);
  }

  static ZoneRect _zoneRect(Rect r) =>
      (left: r.left, top: r.top, width: r.width, height: r.height);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var width = constraints.maxWidth;
        var height = width / _aspectRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * _aspectRatio;
        }
        final size = Size(width, height);
        final moving = _drag == _Drag.move || _drag == _Drag.resize;
        final preview = _preview;

        Positioned box(Rect r, Widget child) => Positioned(
          left: r.left * width,
          top: r.top * height,
          width: r.width * width,
          height: r.height * height,
          child: child,
        );

        return Center(
          child: SizedBox.fromSize(
            size: size,
            child: GestureDetector(
              onTapUp: (d) => _tap(d, size),
              onPanStart: (d) => _panStart(d, size),
              onPanUpdate: (d) => _panUpdate(d, size),
              onPanEnd: (_) => _panEnd(size),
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
                  for (final (:zone, :number) in widget.zones)
                    if (!(moving && zone.id == widget.selectedZoneId))
                      box(
                        _rectOf(zone),
                        _ZoneBox(
                          number: number,
                          selected: zone.id == widget.selectedZoneId,
                        ),
                      ),
                  if (preview != null)
                    box(
                      preview,
                      _ZoneBox(
                        number: moving
                            ? widget.zones
                                  .firstWhere(
                                    (z) => z.zone.id == widget.selectedZoneId,
                                  )
                                  .number
                            : null,
                        selected: true,
                      ),
                    ),
                  if (_drag == _Drag.cut)
                    CustomPaint(painter: _CutPainter(_start, _current)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Outline of a zone with its "Étape N" label and, when selected, corner
/// handles.
class _ZoneBox extends StatelessWidget {
  const _ZoneBox({required this.number, required this.selected});

  /// Null for a zone being drawn.
  final int? number;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    const handle = SizedBox.square(
      dimension: 16,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.accent,
          shape: BoxShape.circle,
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: selected ? 0.12 : 0.05),
              border: Border.all(
                color: AppColors.accent,
                width: selected ? 3 : 2,
              ),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        if (number != null)
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: const BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(6),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Text(
                'Étape $number',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        if (selected) ...[
          const Positioned(left: -8, top: -8, child: handle),
          const Positioned(right: -8, top: -8, child: handle),
          const Positioned(left: -8, bottom: -8, child: handle),
          const Positioned(right: -8, bottom: -8, child: handle),
        ],
      ],
    );
  }
}

/// Line drawn with the cut tool.
class _CutPainter extends CustomPainter {
  _CutPainter(this.start, this.end);

  final Offset start;
  final Offset end;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(start.dx * size.width, start.dy * size.height),
      Offset(end.dx * size.width, end.dy * size.height),
      Paint()
        ..color = AppColors.missingText
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CutPainter oldDelegate) =>
      oldDelegate.start != start || oldDelegate.end != end;
}
