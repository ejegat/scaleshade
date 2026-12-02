import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// Only ManualPage: the database's Paint class would hide Flutter's Paint.
import '../../core/database/app_database.dart' show ManualPage;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/screen_header.dart';
import 'manual_repository.dart';
import 'page_images.dart';

/// "Recadrer la page": rotate by quarter turns and drag a frame to keep part
/// of the page. Replaces the page image (its annotations are cleared).
class CropScreen extends ConsumerStatefulWidget {
  const CropScreen({
    super.key,
    required this.page,
    required this.store,
    this.hasZones = false,
  });

  final ManualPage page;
  final PhotoStore store;

  /// The page has step zones, which cropping clears.
  final bool hasZones;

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
  });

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
      final result = await cropPage(
        await file.readAsBytes(),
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
      messenger.showSnackBar(
        const SnackBar(content: Text('Le recadrage n’a pas pu être fait.')),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final changed = _turns != 0 || _frame != const Rect.fromLTWH(0, 0, 1, 1);
    final lost = [
      if (widget.page.annotations != null) 'annotations',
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
                              const Text(
                                'Tirez les coins du cadre, ou le cadre '
                                'entier, pour garder la partie utile.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              OutlinedButton.icon(
                                onPressed: _saving ? null : () => _rotate(-1),
                                icon: const Icon(Icons.rotate_left),
                                label: const Text('Pivoter à gauche'),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _saving ? null : () => _rotate(1),
                                icon: const Icon(Icons.rotate_right),
                                label: const Text('Pivoter à droite'),
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: _saving || !changed
                                    ? null
                                    : () => setState(() {
                                        _turns = 0;
                                        _frame = const Rect.fromLTWH(
                                          0,
                                          0,
                                          1,
                                          1,
                                        );
                                      }),
                                child: const Text('Tout réinitialiser'),
                              ),
                              const Spacer(),
                              if (lost.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.toCheck,
                                    borderRadius: BorderRadius.circular(10),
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
                              FilledButton(
                                onPressed: _saving || !changed ? null : _apply,
                                child: _saving
                                    ? const SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Valider'),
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
              onPanStart: (d) => _dragging = _hit(d.localPosition, size),
              onPanUpdate: (d) => _drag(d.delta, size),
              onPanEnd: (_) => _dragging = null,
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
                  CustomPaint(painter: _FramePainter(_frame)),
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
