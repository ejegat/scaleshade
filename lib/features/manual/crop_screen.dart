import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';

// Only ManualPage: the database's Paint class would hide Flutter's Paint.
import '../../core/database/app_database.dart' show ManualPage;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/screen_header.dart';
import 'manual_repository.dart';
import 'page_images.dart';

/// "Recadrer la page": rotate by quarter turns and drag a frame to keep part
/// of the page, or straighten a photo taken at an angle by placing the four
/// corners of the sheet. Replaces the page image (its annotations are
/// cleared).
class CropScreen extends ConsumerStatefulWidget {
  const CropScreen({
    super.key,
    required this.page,
    required this.store,
    this.hasZones = false,
    this.hasVariantNotes = false,
  });

  final ManualPage page;
  final PhotoStore store;

  /// The page has step zones, which cropping clears.
  final bool hasZones;

  /// A scheme variant has notes on the page.
  final bool hasVariantNotes;

  @override
  ConsumerState<CropScreen> createState() => _CropScreenState();
}

/// Which part of the frame is being dragged.
enum _Handle { topLeft, topRight, bottomLeft, bottomRight, move }

class _CropScreenState extends ConsumerState<CropScreen> {
  int _turns = 0;

  /// Kept part, as fractions of the (rotated) page.
  Rect _frame = const Rect.fromLTWH(0, 0, 1, 1);
  _Handle? _dragging;
  bool _saving = false;

  /// Corners of the sheet on a photo taken at an angle (top left, top right,
  /// bottom right, bottom left, as fractions of the rotated page); null when
  /// cropping with a straight frame.
  List<Offset>? _quad;
  int? _draggedCorner;
  bool _detecting = false;

  /// The last detection found no sheet: the corners were placed by default.
  bool _notFound = false;

  static const _minSide = 0.05;

  double get _aspectRatio {
    final w = widget.page.imageWidth;
    final h = widget.page.imageHeight;
    final ratio = (w > 0 && h > 0) ? w / h : 210 / 297;
    return _turns.isOdd ? 1 / ratio : ratio;
  }

  void _rotate(int delta) => setState(() {
    _turns = (_turns + delta) % 4;
    _frame = const Rect.fromLTWH(0, 0, 1, 1);
    _quad = null;
    _notFound = false;
  });

  /// Finds the sheet on the photo and places the four corners on it; they
  /// start at the frame's corners when the sheet does not stand out.
  Future<void> _straighten() async {
    setState(() => _detecting = true);
    List<FracPoint>? corners;
    try {
      final file = widget.store.fileOf(widget.page.imagePath);
      corners = await findSheetCorners(
        await file.readAsBytes(),
        quarterTurns: _turns,
      );
    } on Exception {
      corners = null;
    }
    if (!mounted) return;
    setState(() {
      _detecting = false;
      _notFound = corners == null;
      _quad = corners == null
          ? const [
              Offset(0.05, 0.05),
              Offset(0.95, 0.05),
              Offset(0.95, 0.95),
              Offset(0.05, 0.95),
            ]
          : [for (final c in corners) Offset(c.x, c.y)];
    });
  }

  int? _hitCorner(Offset point, Size size) {
    const reach = 40.0;
    final quad = _quad!;
    for (var k = 0; k < 4; k++) {
      final c = Offset(quad[k].dx * size.width, quad[k].dy * size.height);
      if ((c - point).distance <= reach) return k;
    }
    return null;
  }

  void _dragCorner(Offset delta, Size size) {
    final k = _draggedCorner;
    if (k == null) return;
    final c = _quad![k];
    setState(() {
      _quad = [..._quad!]
        ..[k] = Offset(
          (c.dx + delta.dx / size.width).clamp(0.0, 1.0),
          (c.dy + delta.dy / size.height).clamp(0.0, 1.0),
        );
    });
  }

  _Handle? _hit(Offset point, Size size) {
    // Corners within 32 px win; inside the frame moves it.
    const reach = 32.0;
    Offset px(Offset f) => Offset(f.dx * size.width, f.dy * size.height);
    final corners = {
      _Handle.topLeft: px(_frame.topLeft),
      _Handle.topRight: px(_frame.topRight),
      _Handle.bottomLeft: px(_frame.bottomLeft),
      _Handle.bottomRight: px(_frame.bottomRight),
    };
    for (final MapEntry(:key, :value) in corners.entries) {
      if ((value - point).distance <= reach) return key;
    }
    final f = Offset(point.dx / size.width, point.dy / size.height);
    return _frame.contains(f) ? _Handle.move : null;
  }

  void _drag(Offset delta, Size size) {
    final d = Offset(delta.dx / size.width, delta.dy / size.height);
    var l = _frame.left, t = _frame.top, r = _frame.right, b = _frame.bottom;
    switch (_dragging) {
      case null:
        return;
      case _Handle.move:
        final dx = d.dx.clamp(-l, 1 - r);
        final dy = d.dy.clamp(-t, 1 - b);
        l += dx;
        r += dx;
        t += dy;
        b += dy;
      case _Handle.topLeft:
        l = (l + d.dx).clamp(0.0, r - _minSide);
        t = (t + d.dy).clamp(0.0, b - _minSide);
      case _Handle.topRight:
        r = (r + d.dx).clamp(l + _minSide, 1.0);
        t = (t + d.dy).clamp(0.0, b - _minSide);
      case _Handle.bottomLeft:
        l = (l + d.dx).clamp(0.0, r - _minSide);
        b = (b + d.dy).clamp(t + _minSide, 1.0);
      case _Handle.bottomRight:
        r = (r + d.dx).clamp(l + _minSide, 1.0);
        b = (b + d.dy).clamp(t + _minSide, 1.0);
    }
    setState(() => _frame = Rect.fromLTRB(l, t, r, b));
  }

  Future<void> _apply() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = widget.store.fileOf(widget.page.imagePath);
      final bytes = await file.readAsBytes();
      final quad = _quad;
      final result = quad != null
          ? await rectifyPage(
              bytes,
              quarterTurns: _turns,
              corners: [for (final c in quad) (x: c.dx, y: c.dy)],
            )
          : await cropPage(
              bytes,
              quarterTurns: _turns,
              left: _frame.left,
              top: _frame.top,
              width: _frame.width,
              height: _frame.height,
            );
      final path = await widget.store.saveBytes(
        result.bytes,
        folder: manualFolder(widget.page.kitId),
      );
      await ref
          .read(manualRepositoryProvider)
          .replaceImage(
            widget.page.id,
            path: path,
            width: result.width,
            height: result.height,
          );
      await widget.store.delete(widget.page.imagePath);
      if (mounted) Navigator.pop(context);
    } on Exception {
      messenger.showNotice('Le recadrage n’a pas pu être fait.');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final changed =
        _turns != 0 ||
        _quad != null ||
        _frame != const Rect.fromLTWH(0, 0, 1, 1);
    final lost = [
      if (widget.page.annotations != null || widget.hasVariantNotes)
        'annotations',
      if (widget.hasZones) 'zones d’étapes',
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: 'Recadrer la page ${widget.page.pageNumber}'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _cropArea()),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 300,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _quad == null
                                    ? 'Tirez les coins du cadre, ou le cadre '
                                          'entier, pour garder la partie '
                                          'utile.'
                                    : 'Placez chaque coin sur un coin de la '
                                          'feuille : la page sera remise '
                                          'droite, comme scannée.',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Flexible(
                                    child: UnderlineButton(
                                      label: _quad == null
                                          ? 'Redresser une photo de biais'
                                          : 'Détecter à nouveau',
                                      icon: Icons.crop_free,
                                      onPressed: _saving || _detecting
                                          ? null
                                          : _straighten,
                                    ),
                                  ),
                                  if (_detecting) ...[
                                    const SizedBox(width: NuancierMetrics.gapS),
                                    const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (_notFound) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.toCheck,
                                    borderRadius: BorderRadius.circular(
                                      NuancierMetrics.radius,
                                    ),
                                  ),
                                  child: const Text(
                                    'Bords de la feuille non repérés : '
                                    'placez les quatre coins à la main.',
                                    style: TextStyle(
                                      color: AppColors.toCheckText,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: UnderlineButton(
                                  label: 'Pivoter à gauche',
                                  icon: Icons.rotate_left,
                                  onPressed: _saving ? null : () => _rotate(-1),
                                ),
                              ),
                              const SizedBox(height: NuancierMetrics.gapS),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: UnderlineButton(
                                  label: 'Pivoter à droite',
                                  icon: Icons.rotate_right,
                                  onPressed: _saving ? null : () => _rotate(1),
                                ),
                              ),
                              const SizedBox(height: NuancierMetrics.gapS),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: UnderlineButton(
                                  label: 'Tout réinitialiser',
                                  onPressed: _saving || !changed
                                      ? null
                                      : () => setState(() {
                                          _turns = 0;
                                          _quad = null;
                                          _notFound = false;
                                          _frame = const Rect.fromLTWH(
                                            0,
                                            0,
                                            1,
                                            1,
                                          );
                                        }),
                                ),
                              ),
                              const Spacer(),
                              if (lost.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.toCheck,
                                    borderRadius: BorderRadius.circular(
                                      NuancierMetrics.radius,
                                    ),
                                  ),
                                  child: Text(
                                    'Les ${lost.join(' et les ')} de cette '
                                    'page seront effacées.',
                                    style: TextStyle(
                                      color: AppColors.toCheckText,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              Row(
                                children: [
                                  Expanded(
                                    child: SwatchButton(
                                      label: _quad == null
                                          ? 'Recadrer la page'
                                          : 'Redresser la page',
                                      onPressed: _saving || !changed
                                          ? null
                                          : _apply,
                                    ),
                                  ),
                                  if (_saving) ...[
                                    const SizedBox(width: NuancierMetrics.gapM),
                                    const SizedBox.square(
                                      dimension: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cropArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        var width = constraints.maxWidth;
        var height = width / _aspectRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * _aspectRatio;
        }
        final size = Size(width, height);
        return Center(
          child: SizedBox.fromSize(
            size: size,
            child: GestureDetector(
              onPanStart: (d) {
                if (_quad != null) {
                  _draggedCorner = _hitCorner(d.localPosition, size);
                } else {
                  _dragging = _hit(d.localPosition, size);
                }
              },
              onPanUpdate: (d) => _quad != null
                  ? _dragCorner(d.delta, size)
                  : _drag(d.delta, size),
              onPanEnd: (_) {
                _dragging = null;
                _draggedCorner = null;
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RotatedBox(
                    quarterTurns: _turns,
                    child: Image.file(
                      widget.store.fileOf(widget.page.imagePath),
                      fit: BoxFit.fill,
                    ),
                  ),
                  CustomPaint(
                    painter: _quad == null
                        ? _FramePainter(_frame)
                        : _QuadPainter(_quad!),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Darkens what is cut off and draws the frame with its corner handles.
class _FramePainter extends CustomPainter {
  _FramePainter(this.frame);

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      frame.left * size.width,
      frame.top * size.height,
      frame.right * size.width,
      frame.bottom * size.height,
    );
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRect(rect),
    );
    canvas.drawPath(outside, Paint()..color = const Color(0x99000000));
    canvas.drawRect(
      rect,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final handle = Paint()..color = AppColors.accent;
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.drawCircle(corner, 10, handle);
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => oldDelegate.frame != frame;
}

/// Darkens what lies outside the sheet's four corners and draws them.
class _QuadPainter extends CustomPainter {
  _QuadPainter(this.corners);

  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final c in corners) Offset(c.dx * size.width, c.dy * size.height),
    ];
    final sheet = Path()..addPolygon(points, true);
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      sheet,
    );
    canvas.drawPath(outside, Paint()..color = const Color(0x99000000));
    canvas.drawPath(
      sheet,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final handle = Paint()..color = AppColors.accent;
    final ring = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final p in points) {
      canvas.drawCircle(p, 18, handle);
      canvas.drawCircle(p, 18, ring);
    }
  }

  @override
  bool shouldRepaint(_QuadPainter oldDelegate) =>
      oldDelegate.corners != corners;
}
