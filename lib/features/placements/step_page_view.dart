import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/swatch_dot.dart';
import '../manual/annotations.dart';
import '../reading/part_codes.dart' show CodeMark;
import '../steps/zone_editor.dart' show DashedRectPainter;
import 'placement_repository.dart';

/// Number and colour of a palette swatch, as drawn on the page.
typedef SwatchLook = ({int number, int? color});

/// The part of a manual page covered by one step (its zone), with the
/// colours placed on it. Two fingers zoom; a tap gives the point as a
/// fraction of the whole page, so placements stay valid whatever the zone.
class StepPageView extends StatelessWidget {
  const StepPageView({
    super.key,
    required this.page,
    required this.zone,
    required this.store,
    required this.placements,
    required this.looks,
    required this.onTapPage,
    required this.onTapPlacement,
    this.strokes = const [],
    this.highlightedId,
    this.previewMarks = const [],
  });

  final ManualPage page;
  final StepZone zone;
  final PhotoStore store;

  /// Placements of this step on this page.
  final List<PlacedSwatch> placements;

  /// Look of each swatch, by swatch id.
  final Map<int, SwatchLook> looks;
  final ValueChanged<Offset> onTapPage;
  final ValueChanged<PlacedSwatch> onTapPlacement;

  /// Eric's annotations of the page; empty to hide them.
  final List<Stroke> strokes;

  /// Placement drawn with an outline (being moved).
  final int? highlightedId;

  /// Colour codes read next to the parts on this page, shown as a preview.
  final List<CodeMark> previewMarks;

  /// A page with an unknown size is shown as A4 portrait.
  double get _pageRatio {
    final w = page.imageWidth;
    final h = page.imageHeight;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Size of the zone on screen: as large as fits, page proportions kept.
        final zoneRatio = zone.width * _pageRatio / zone.height;
        var width = constraints.maxWidth;
        var height = width / zoneRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * zoneRatio;
        }
        // The whole page at that scale, shifted so the zone is in view.
        final pageSize = Size(width / zone.width, height / zone.height);
        return InteractiveViewer(
          maxScale: 5,
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              child: ClipRect(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: -zone.left * pageSize.width,
                      top: -zone.top * pageSize.height,
                      width: pageSize.width,
                      height: pageSize.height,
                      child: _page(pageSize),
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

  Widget _page(Size size) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => onTapPage(
        Offset(
          (details.localPosition.dx / size.width).clamp(0.0, 1.0),
          (details.localPosition.dy / size.height).clamp(0.0, 1.0),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Image.file(
            store.fileOf(page.imagePath),
            fit: BoxFit.fill,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: Colors.white,
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
          if (strokes.isNotEmpty)
            IgnorePointer(child: CustomPaint(painter: StrokesPainter(strokes))),
          for (final mark in previewMarks) _previewMark(mark, size),
          for (final placed in placements)
            if (looks[placed.placement.swatchId] case final look?)
              _PlacedDot.positioned(
                placed: placed,
                size: size,
                child: _PlacedDot(
                  placed: placed,
                  look: look,
                  // Near the right edge of the page, the dot goes to the left.
                  leftward: placed.placement.x > 0.85,
                  highlighted: placed.placement.id == highlightedId,
                  onTap: () => onTapPlacement(placed),
                ),
              ),
        ],
      ),
    );
  }
}

/// A colour code read on the page (preview, brick 7c-1): the box in
/// dashed orange, with the part it goes with or « à attribuer ».
Widget _previewMark(CodeMark mark, Size size) {
  final box = Rect.fromLTWH(
    mark.box.left * size.width,
    mark.box.top * size.height,
    mark.box.width * size.width,
    mark.box.height * size.height,
  ).inflate(3);
  final part = mark.part;
  return Positioned(
    left: box.left,
    top: box.top,
    child: IgnorePointer(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: box.width,
            height: box.height,
            child: const CustomPaint(
              painter: DashedRectPainter(color: AppColors.accent, width: 2),
            ),
          ),
          const SizedBox(width: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.toCheck,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.accent),
            ),
            child: Text(
              part == null
                  ? '${mark.code} · à attribuer'
                  : '${mark.code} → $part',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.toCheckText,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A swatch placed on a part. A small anchor marks the tapped point; the
/// numbered dot and the part reference sit beside it, joined by a thin line,
/// so the reference printed on the manual stays readable. Painted colours
/// keep their hue and get a check mark.
class _PlacedDot extends StatelessWidget {
  const _PlacedDot({
    required this.placed,
    required this.look,
    required this.leftward,
    required this.highlighted,
    required this.onTap,
  });

  static const double dot = 32;
  static const double boxWidth = 140;
  static const double boxHeight = 64;

  /// Offset of the dot centre from the anchor.
  static const double reach = 30;

  /// Positions the box so that its anchor is on the placement's point.
  static Widget positioned({
    required PlacedSwatch placed,
    required Size size,
    required _PlacedDot child,
  }) {
    final x = placed.placement.x * size.width;
    final y = placed.placement.y * size.height;
    return Positioned(
      left: child.leftward ? x - boxWidth : x,
      top: y - boxHeight,
      width: boxWidth,
      height: boxHeight,
      child: child,
    );
  }

  final PlacedSwatch placed;
  final SwatchLook look;
  final bool leftward;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final painted = placed.placement.isPainted;
    // Anchor at the bottom corner of the box, on the placement's point.
    final anchor = Offset(leftward ? boxWidth : 0, boxHeight);
    final centre = anchor + Offset(leftward ? -reach : reach, -reach);
    final label = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: painted ? AppColors.inStock : AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: painted ? AppColors.inStockText : AppColors.border,
        ),
      ),
      child: Text(
        painted ? '${placed.part.reference} ✓' : placed.part.reference,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: painted ? AppColors.inStockText : AppColors.text,
        ),
      ),
    );
    final dotWidget = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: highlighted ? AppColors.accent : AppColors.surface,
          width: highlighted ? 3 : 2,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SwatchDot(number: look.number, color: look.color, size: dot),
          if (painted)
            Positioned(
              right: -6,
              bottom: -6,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.inStockText,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                child: const Icon(Icons.check, size: 11, color: Colors.white),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      button: true,
      label:
          'Couleur ${look.number} sur ${placed.part.reference}'
          '${painted ? ', peinte' : ''}',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IgnorePointer(
            child: CustomPaint(
              size: const Size(boxWidth, boxHeight),
              painter: _LeaderPainter(from: anchor, to: centre),
            ),
          ),
          Positioned(
            left: leftward ? null : centre.dx - dot / 2 - 2,
            right: leftward ? boxWidth - centre.dx - dot / 2 - 2 : null,
            top: centre.dy - dot / 2 - 2,
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: leftward ? TextDirection.rtl : TextDirection.ltr,
                children: [dotWidget, const SizedBox(width: 4), label],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin line from the tapped point to the dot, with a small anchor point.
class _LeaderPainter extends CustomPainter {
  const _LeaderPainter({required this.from, required this.to});

  final Offset from;
  final Offset to;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()
      ..color = AppColors.text
      ..strokeWidth = 1.5;
    final light = Paint()
      ..color = AppColors.surface
      ..strokeWidth = 3.5;
    canvas
      ..drawLine(from, to, light)
      ..drawLine(from, to, dark)
      ..drawCircle(from, 4.5, light)
      ..drawCircle(from, 3, dark);
  }

  @override
  bool shouldRepaint(_LeaderPainter old) => old.from != from || old.to != to;
}
