import 'dart:math';

import 'package:material_ui/material_ui.dart';

// Only these: the database's Paint class would hide Flutter's Paint.
import '../../core/database/app_database.dart' show ManualPage;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import 'step_repository.dart';

/// Tools of the zone editor: [merge] and [cut] are for steps only.
enum StepTool { draw, merge, cut }

/// A zone shown on the page: a step's zone ("Étape 3"), or a sprue's on the
/// parts plan. [group] tells zones that can be merged apart (the step).
typedef EditorZone = ({
  int id,
  ZoneRect rect,
  String label,
  bool proposed,
  int group,
});

/// A zone the reading found, shown for comparison only (not editable).
/// A small box over something read on the page (a part number on the
/// parts plan), touched to correct it; [muted] ones are greyed.
typedef EditorMark = ({int id, ZoneRect rect, bool muted});

/// A box shown over the page and not editable here, in its colour: on the
/// markers screen, the boxes taken from the guided entry (brick 7e).
typedef FixedBox = ({ZoneRect rect, Color color});

/// A zone read by the automatic reading, with the number of Eric's own step
/// it overlaps (null when none).
typedef PreviewZone = ({ZoneRect rect, int number, int? own});

/// Height of a zone's label, in pixels: a zone far enough from the top of
/// the page has its label above it, so the printed step number stays
/// visible.
const _labelHeight = 24.0;

/// What the current drag gesture does.
enum _Drag { none, newZone, move, resize, cut }

/// A manual page with its zones, edited with a finger or the stylus:
/// draw a zone, tap to select, drag a selected zone or its corners, merge
/// with another step, or cut with a line. Two fingers (or the − / + buttons)
/// zoom and move the page.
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
    this.onMerge,
    this.onCut,
    this.onHint,
    this.previewZones = const [],
    this.marks = const [],
    this.onMarkTap,
    this.fixedBoxes = const [],
    this.minSide = 0.02,
    this.maxZoom = 6,
    this.zoneColor,
  });

  /// Smallest zone side, as a fraction of the page: small for the markers
  /// of a page (brick 7e).
  final double minSide;

  /// Largest zoom factor.
  final double maxZoom;

  /// Colour of a zone's group: zones are then plain outlines with no label
  /// (the markers of a page). Null: zones with their label.
  final Color Function(int group)? zoneColor;

  /// Boxes drawn over the page, touched before the zones.
  final List<EditorMark> marks;
  final ValueChanged<int>? onMarkTap;

  /// Boxes drawn over the page, untouchable.
  final List<FixedBox> fixedBoxes;

  final ManualPage page;

  /// Zones read automatically, drawn over the page for comparison.
  final List<PreviewZone> previewZones;
  final PhotoStore store;
  final List<EditorZone> zones;
  final int? selectedZoneId;
  final StepTool tool;

  /// A zone was touched (its id), or the page outside any zone (null).
  final ValueChanged<int?> onSelect;
  final ValueChanged<ZoneRect> onCreate;

  /// The selected zone was moved or resized.
  final void Function(int id, ZoneRect rect) onChange;

  /// Merge tool: a zone of another group was tapped while one is selected.
  final ValueChanged<int>? onMerge;
  final void Function(int id, {required bool horizontal, required double at})?
  onCut;

  /// Short message when a gesture could not be used.
  final ValueChanged<String>? onHint;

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

  double get _minSide => widget.minSide;

  double get _maxZoom => widget.maxZoom;

  /// Zoom factor (1 = whole page visible) and position of the page's top
  /// left corner in the view; null centres the page.
  double _zoom = 1;
  Offset? _topLeft;

  /// Two-finger gesture in progress, and its starting values.
  bool _zooming = false;
  double _zoomStart = 1;
  double _scaleBase = 1;
  Offset _focalStart = Offset.zero;
  Offset _topLeftStart = Offset.zero;

  /// Sizes from the last layout: the view, and the page at zoom 1.
  Size _view = Size.zero;
  Size _base = Size.zero;

  Size get _pageSize => _base * _zoom;

  /// Keeps the page centred when smaller than the view, and covering it
  /// when larger.
  Offset _clamp(Offset? topLeft, Size page) {
    double axis(double? value, double pageSide, double viewSide) =>
        pageSide <= viewSide
        ? (viewSide - pageSide) / 2
        : (value ?? (viewSide - pageSide) / 2).clamp(viewSide - pageSide, 0);
    return Offset(
      axis(topLeft?.dx, page.width, _view.width),
      axis(topLeft?.dy, page.height, _view.height),
    );
  }

  Offset get _origin => _clamp(_topLeft, _pageSize);

  /// Zooms to [zoom] keeping the point [focus] of the view in place.
  void _zoomAround(Offset focus, double zoom) {
    final next = zoom.clamp(1.0, _maxZoom);
    final pagePoint = (focus - _origin) / _zoom;
    setState(() {
      _zoom = next;
      _topLeft = _clamp(focus - pagePoint * next, _base * next);
    });
  }

  void _fit() => setState(() {
    _zoom = 1;
    _topLeft = null;
  });

  double get _aspectRatio {
    final w = widget.page.imageWidth;
    final h = widget.page.imageHeight;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  EditorZone? get _selected =>
      widget.zones.where((z) => z.id == widget.selectedZoneId).firstOrNull;

  static Rect _rectOf(EditorZone z) =>
      Rect.fromLTWH(z.rect.left, z.rect.top, z.rect.width, z.rect.height);

  Offset _fraction(Offset local, Size size) => Offset(
    (local.dx / size.width).clamp(0.0, 1.0),
    (local.dy / size.height).clamp(0.0, 1.0),
  );

  /// Smallest zone under [point], so a zone inside another stays reachable;
  /// failing that, a small one within reach of the finger.
  EditorZone? _zoneAt(Offset point) {
    EditorZone? best;
    double area(EditorZone z) => z.rect.width * z.rect.height;
    for (final zone in widget.zones) {
      if (!_rectOf(zone).contains(point)) continue;
      if (best == null || area(zone) < area(best)) best = zone;
    }
    if (best != null) return best;
    final slack = Offset(12 / _pageSize.width, 12 / _pageSize.height);
    for (final zone in widget.zones) {
      final r = _rectOf(zone);
      if (!Rect.fromLTRB(
        r.left - slack.dx,
        r.top - slack.dy,
        r.right + slack.dx,
        r.bottom + slack.dy,
      ).contains(point)) {
        continue;
      }
      if (best == null || area(zone) < area(best)) best = zone;
    }
    return best;
  }

  void _tap(TapUpDetails details) {
    final point = _fraction(details.localPosition - _origin, _pageSize);
    if (widget.onMarkTap case final onMarkTap?) {
      // A little room around the small boxes, for the finger.
      final slack = Offset(12 / _pageSize.width, 12 / _pageSize.height);
      for (final m in widget.marks) {
        final r = Rect.fromLTWH(
          m.rect.left,
          m.rect.top,
          m.rect.width,
          m.rect.height,
        );
        if (Rect.fromLTRB(
          r.left - slack.dx,
          r.top - slack.dy,
          r.right + slack.dx,
          r.bottom + slack.dy,
        ).contains(point)) {
          onMarkTap(m.id);
          return;
        }
      }
    }
    final hit = _zoneAt(point);
    final selected = _selected;
    if (widget.tool == StepTool.merge &&
        selected != null &&
        hit != null &&
        hit.group != selected.group) {
      widget.onMerge?.call(hit.id);
    } else {
      widget.onSelect(hit?.id);
    }
  }

  void _scaleStart(ScaleStartDetails details) {
    _zooming = details.pointerCount >= 2;
    if (_zooming) {
      _startZoom(details.localFocalPoint, 1);
    } else {
      _dragStart(details.localFocalPoint - _origin, _pageSize);
    }
  }

  void _startZoom(Offset focal, double scale) {
    _zooming = true;
    _zoomStart = _zoom;
    _scaleBase = scale;
    _focalStart = focal;
    _topLeftStart = _origin;
  }

  void _scaleUpdate(ScaleUpdateDetails details) {
    if (!_zooming && details.pointerCount >= 2) {
      // A second finger came down: stop drawing, start zooming.
      setState(() {
        _drag = _Drag.none;
        _original = null;
      });
      _startZoom(details.localFocalPoint, details.scale);
    }
    if (_zooming) {
      final zoom = (_zoomStart * details.scale / _scaleBase).clamp(
        1.0,
        _maxZoom,
      );
      final pagePoint = (_focalStart - _topLeftStart) / _zoomStart;
      setState(() {
        _zoom = zoom;
        _topLeft = _clamp(
          details.localFocalPoint - pagePoint * zoom,
          _base * zoom,
        );
      });
      return;
    }
    _dragUpdate(details.localFocalPoint - _origin, _pageSize);
  }

  void _scaleEnd(ScaleEndDetails details) {
    if (_zooming) {
      _zooming = false;
      return;
    }
    _panEnd(_pageSize);
  }

  void _dragStart(Offset local, Size size) {
    _start = _current = _fraction(local, size);
    _drag = _Drag.none;
    final selected = _selected;
    if (selected != null && widget.tool != StepTool.cut) {
      final rect = _rectOf(selected);
      // A small box keeps its middle for moving it.
      final reach = min(
        32.0,
        min(rect.width * size.width, rect.height * size.height) * 0.35,
      );
      for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        final corner = Offset(
          (x == 0 ? rect.left : rect.right) * size.width,
          (y == 0 ? rect.top : rect.bottom) * size.height,
        );
        if ((corner - local).distance <= reach) {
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

  void _dragUpdate(Offset local, Size size) {
    if (_drag == _Drag.none) return;
    setState(() => _current = _fraction(local, size));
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
        if (preview.width >= _minSide * 1.5 && preview.height >= _minSide) {
          widget.onCreate(_zoneRect(preview));
        }
      case _Drag.move || _Drag.resize when preview != null && selected != null:
        widget.onChange(selected.id, _zoneRect(preview));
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

  void _cut(EditorZone zone, Size size) {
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
      widget.onHint?.call('Tracez le trait à travers la zone sélectionnée.');
      return;
    }
    widget.onCut?.call(zone.id, horizontal: horizontal, at: at);
  }

  static ZoneRect _zoneRect(Rect r) =>
      (left: r.left, top: r.top, width: r.width, height: r.height);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _view = constraints.biggest;
        var width = constraints.maxWidth;
        var height = width / _aspectRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * _aspectRatio;
        }
        _base = Size(width, height);
        final page = _pageSize;
        final origin = _origin;
        final moving = _drag == _Drag.move || _drag == _Drag.resize;
        final preview = _preview;

        // Zones are laid out at the zoomed size (not scaled), so their
        // labels keep a readable size.
        Positioned box(Rect r, Widget child) => Positioned(
          left: r.left * page.width,
          top: r.top * page.height,
          width: r.width * page.width,
          height: r.height * page.height,
          child: child,
        );

        return ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _tap,
                  onScaleStart: _scaleStart,
                  onScaleUpdate: _scaleUpdate,
                  onScaleEnd: _scaleEnd,
                  child: Stack(
                    children: [
                      Positioned(
                        left: origin.dx,
                        top: origin.dy,
                        width: page.width,
                        height: page.height,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              widget.store.fileOf(widget.page.imagePath),
                              fit: BoxFit.fill,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: Colors.white,
                                child: Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                            for (final zone in widget.zones)
                              if (!(moving && zone.id == widget.selectedZoneId))
                                box(
                                  _rectOf(zone),
                                  widget.zoneColor != null
                                      ? _OutlineBox(
                                          color: widget.zoneColor!(zone.group),
                                          selected:
                                              zone.id == widget.selectedZoneId,
                                          proposed: zone.proposed,
                                        )
                                      : _ZoneBox(
                                          label: zone.label,
                                          selected:
                                              zone.id == widget.selectedZoneId,
                                          proposed: zone.proposed,
                                          labelAbove:
                                              _rectOf(zone).top * page.height >=
                                              _labelHeight,
                                        ),
                                ),
                            for (final fixed in widget.fixedBoxes)
                              box(
                                Rect.fromLTWH(
                                  fixed.rect.left,
                                  fixed.rect.top,
                                  fixed.rect.width,
                                  fixed.rect.height,
                                ).inflate(2 / page.height),
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: fixed.color.withValues(
                                        alpha: 0.12,
                                      ),
                                      border: Border.all(
                                        color: fixed.color,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            for (final mark in widget.marks)
                              box(
                                Rect.fromLTWH(
                                  mark.rect.left,
                                  mark.rect.top,
                                  mark.rect.width,
                                  mark.rect.height,
                                ).inflate(3 / page.height),
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: mark.muted
                                          ? AppColors.textSecondary.withValues(
                                              alpha: 0.35,
                                            )
                                          : AppColors.closeMatch.withValues(
                                              alpha: 0.35,
                                            ),
                                      border: Border.all(
                                        color: mark.muted
                                            ? AppColors.textSecondary
                                            : AppColors.closeMatchText,
                                        width: 1.5,
                                      ),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                ),
                              ),
                            for (final (:rect, :number, :own)
                                in widget.previewZones)
                              box(
                                Rect.fromLTWH(
                                  rect.left,
                                  rect.top,
                                  rect.width,
                                  rect.height,
                                ),
                                IgnorePointer(
                                  child: _PreviewBox(number: number, own: own),
                                ),
                              ),
                            if (preview != null)
                              box(
                                preview,
                                widget.zoneColor != null
                                    ? const _OutlineBox(
                                        color: AppColors.accent,
                                        selected: true,
                                      )
                                    : _ZoneBox(
                                        label: moving ? _selected?.label : null,
                                        selected: true,
                                      ),
                              ),
                            if (_drag == _Drag.cut)
                              CustomPaint(
                                painter: _CutPainter(_start, _current),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: _ZoomButtons(
                  zoom: _zoom,
                  maxZoom: _maxZoom,
                  onZoomOut: () =>
                      _zoomAround(_view.center(Offset.zero), _zoom / 1.5),
                  onZoomIn: () =>
                      _zoomAround(_view.center(Offset.zero), _zoom * 1.5),
                  onFit: _fit,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "−", zoom level, "+" and "Ajuster" over the page.
class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons({
    required this.zoom,
    required this.maxZoom,
    required this.onZoomOut,
    required this.onZoomIn,
    required this.onFit,
  });

  final double zoom;
  final double maxZoom;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomIn;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: zoom > 1 ? onZoomOut : null,
            icon: const Icon(Icons.zoom_out),
            tooltip: 'Dézoomer',
          ),
          SizedBox(
            width: 52,
            child: Text(
              '${(zoom * 100).round()} %',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          IconButton(
            onPressed: zoom < maxZoom ? onZoomIn : null,
            icon: const Icon(Icons.zoom_in),
            tooltip: 'Zoomer',
          ),
          TextButton(
            onPressed: zoom > 1 ? onFit : null,
            child: const Text('Ajuster'),
          ),
        ],
      ),
    );
  }
}

/// A small box with no label (a marker of the page): outlined in its
/// kind's colour, dashed while proposed, in orange when selected.
class _OutlineBox extends StatelessWidget {
  const _OutlineBox({
    required this.color,
    required this.selected,
    this.proposed = false,
  });

  final Color color;
  final bool selected;
  final bool proposed;

  /// The outline is drawn this far outside the box, so that it does not
  /// fall on the printed border of the marker.
  static const _out = 4.0;

  @override
  Widget build(BuildContext context) {
    final line = selected ? AppColors.accent : color;
    const width = 3.0;
    const halo = BorderSide(color: Colors.white, width: width + 3);
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Tint of the marker itself.
          Positioned.fill(
            child: ColoredBox(
              color: line.withValues(alpha: selected ? 0.3 : 0.22),
            ),
          ),
          // White halo, then the line, both just outside the box.
          Positioned.fill(
            left: -_out - 1.5,
            top: -_out - 1.5,
            right: -_out - 1.5,
            bottom: -_out - 1.5,
            child: const DecoratedBox(
              decoration: BoxDecoration(border: Border.fromBorderSide(halo)),
            ),
          ),
          Positioned.fill(
            left: -_out,
            top: -_out,
            right: -_out,
            bottom: -_out,
            child: proposed
                ? CustomPaint(
                    painter: DashedRectPainter(color: line, width: width),
                  )
                : DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: line, width: width),
                    ),
                  ),
          ),
          if (selected)
            for (final (l, t) in [
              (-_out - 6, -_out - 6),
              (null, -_out - 6),
              (-_out - 6, null),
              (null, null),
            ])
              Positioned(
                left: l,
                top: t,
                right: l == null ? -_out - 6 : null,
                bottom: t == null ? -_out - 6 : null,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Outline of a zone with its label ("Étape N") and, when selected, corner
/// handles.
class _ZoneBox extends StatelessWidget {
  const _ZoneBox({
    required this.label,
    required this.selected,
    this.proposed = false,
    this.labelAbove = false,
  });

  /// The label sits just above the zone instead of over its top left
  /// corner, where the manual prints the step number.
  final bool labelAbove;

  /// Null for a zone being drawn.
  final String? label;
  final bool selected;

  /// Proposed by the reading, not checked yet: dashed, "à vérifier".
  final bool proposed;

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
          child: proposed
              ? CustomPaint(
                  painter: DashedRectPainter(
                    color: AppColors.accent,
                    width: selected ? 3 : 2,
                    fill: AppColors.accent.withValues(
                      alpha: selected ? 0.12 : 0.04,
                    ),
                  ),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(
                      alpha: selected ? 0.12 : 0.05,
                    ),
                    border: Border.all(
                      color: AppColors.accent,
                      width: selected ? 3 : 2,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
        ),
        if (label case final label?)
          Positioned(
            left: 0,
            top: labelAbove ? -_labelHeight : 0,
            child: Container(
              height: _labelHeight,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: proposed ? AppColors.toCheck : AppColors.accent,
                border: proposed
                    ? Border.all(color: AppColors.accent, width: 1.5)
                    : null,
                borderRadius: labelAbove
                    ? const BorderRadius.vertical(top: Radius.circular(6))
                    : const BorderRadius.only(
                        topLeft: Radius.circular(6),
                        bottomRight: Radius.circular(6),
                      ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: proposed ? AppColors.toCheckText : Colors.white,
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

/// A zone read by the automatic reading, for comparison with Eric's own.
class _PreviewBox extends StatelessWidget {
  const _PreviewBox({required this.number, this.own});

  final int number;

  /// Number of Eric's step under this zone, shown when it differs.
  final int? own;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: DashedRectPainter(
              color: AppColors.closeMatchText,
              width: 2.5,
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: const BoxDecoration(
              color: AppColors.closeMatch,
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(6),
                bottomLeft: Radius.circular(6),
              ),
            ),
            child: Text(
              own == null || own == number
                  ? 'Lu : étape $number'
                  : 'Lu : $number · votre étape $own',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.closeMatchText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A rectangle with a dashed outline, for zones not checked yet.
class DashedRectPainter extends CustomPainter {
  const DashedRectPainter({
    required this.color,
    required this.width,
    this.fill,
  });

  final Color color;
  final double width;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (fill case final f?) canvas.drawRect(rect, Paint()..color = f);
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke;
    const dash = 10.0;
    const gap = 6.0;
    void line(Offset a, Offset b) {
      final length = (b - a).distance;
      final direction = (b - a) / length;
      for (var d = 0.0; d < length; d += dash + gap) {
        canvas.drawLine(
          a + direction * d,
          a + direction * min(d + dash, length),
          paint,
        );
      }
    }

    line(rect.topLeft, rect.topRight);
    line(rect.topRight, rect.bottomRight);
    line(rect.bottomRight, rect.bottomLeft);
    line(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(DashedRectPainter old) =>
      old.color != color || old.width != width || old.fill != fill;
}
