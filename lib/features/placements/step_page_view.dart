import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/swatch_dot.dart';
import '../manual/annotations.dart';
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
          for (final placed in placements)
            if (looks[placed.placement.swatchId] case final look?)
              Positioned(
                // Wide enough for the reference, centred on the point.
                left: placed.placement.x * size.width - _PlacedDot.width / 2,
                top: placed.placement.y * size.height - _PlacedDot.size / 2,
                width: _PlacedDot.width,
                child: _PlacedDot(
                  placed: placed,
                  look: look,
                  highlighted: placed.placement.id == highlightedId,
                  onTap: () => onTapPlacement(placed),
                ),
              ),
        ],
      ),
    );
  }
}

/// A swatch placed on a part: numbered dot, part reference below. Painted
/// colours are faded with a check mark.
class _PlacedDot extends StatelessWidget {
  const _PlacedDot({
    required this.placed,
    required this.look,
    required this.highlighted,
    required this.onTap,
  });

  static const double size = 32;
  static const double width = 88;

  final PlacedSwatch placed;
  final SwatchLook look;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final painted = placed.placement.isPainted;
    return Semantics(
      button: true,
      label:
          'Couleur ${look.number} sur ${placed.part.reference}'
          '${painted ? ', peinte' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: painted ? 0.45 : 1,
              child: Container(
                decoration: highlighted
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accent, width: 3),
                      )
                    : null,
                child: SwatchDot(
                  number: look.number,
                  color: look.color,
                  size: size,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: painted ? AppColors.inStock : AppColors.surface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                painted ? '${placed.part.reference} ✓' : placed.part.reference,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: painted ? AppColors.inStockText : AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
