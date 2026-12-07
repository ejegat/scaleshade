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
/// parts placed on it and their colours. Two fingers zoom; a tap gives the point as a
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
    this.onTapPart,
    this.strokes = const [],
    this.highlightedId,
  });

  final ManualPage page;
  final StepZone zone;
  final PhotoStore store;

  /// Parts placed at this step on this page.
  final List<PlacedPart> placements;

  /// Look of each swatch, by swatch id.
  final Map<int, SwatchLook> looks;
  final ValueChanged<Offset> onTapPage;

  /// A colour of a placed part touched.
  final ValueChanged<PlacedSwatch> onTapPlacement;

  /// The reference of a placed part touched; null to treat it as its first
  /// colour.
  final ValueChanged<PlacedPart>? onTapPart;

  /// Eric's annotations of the page; empty to hide them.
  final List<Stroke> strokes;

  /// Placed part drawn with an outline (being moved).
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
            _PlacedMark.positioned(
              placed: placed,
              size: size,
              child: _PlacedMark(
                placed: placed,
                looks: looks,
                // Near the right edge of the page, the dots go to the left.
                leftward: placed.placement.x > 0.85,
                highlighted: placed.placement.id == highlightedId,
                onTapColour: onTapPlacement,
                onTapLabel: () {
                  if (onTapPart case final onPart?) {
                    onPart(placed);
                  } else if (placed.swatches case [final first, ...]) {
                    onTapPlacement(first);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// A placed part. A small anchor marks the tapped point; the numbered dots
/// of its colours and the part reference sit beside it, joined by a thin
/// line, so the reference printed on the manual stays readable. Painted
/// colours keep their hue and get a check mark.
class _PlacedMark extends StatelessWidget {
  const _PlacedMark({
    required this.placed,
    required this.looks,
    required this.leftward,
    required this.highlighted,
    required this.onTapColour,
    required this.onTapLabel,
  });

  static const double dot = 32;
  static const double gap = 4;
  static const double boxHeight = 64;

  /// Offset of the first dot centre from the anchor.
  static const double reach = 30;

  /// Room for the part reference.
  static const double labelWidth = 90;

  static double widthOf(PlacedPart placed) =>
      reach + dot / 2 + placed.colours.length * (dot + gap) + labelWidth;

  /// Positions the box so that its anchor is on the placed part's point.
  static Widget positioned({
    required PlacedPart placed,
    required Size size,
    required _PlacedMark child,
  }) {
    final x = placed.placement.x * size.width;
    final y = placed.placement.y * size.height;
    final width = widthOf(placed);
    return Positioned(
      left: child.leftward ? x - width : x,
      top: y - boxHeight,
      width: width,
      height: boxHeight,
      child: child,
    );
  }

  final PlacedPart placed;
  final Map<int, SwatchLook> looks;
  final bool leftward;
  final bool highlighted;
  final ValueChanged<PlacedSwatch> onTapColour;
  final VoidCallback onTapLabel;

  @override
  Widget build(BuildContext context) {
    final width = widthOf(placed);
    final colours = placed.swatches;
    final allPainted = colours.isNotEmpty && colours.every((c) => c.isPainted);
    // Anchor at the bottom corner of the box, on the placed part's point.
    final anchor = Offset(leftward ? width : 0, boxHeight);
    final centre = anchor + Offset(leftward ? -reach : reach, -reach);
    final (labelFill, labelText, labelBorder) = allPainted
        ? (AppColors.inStock, AppColors.inStockText, AppColors.inStockText)
        : (AppColors.surface, AppColors.text, AppColors.border);
    final label = Semantics(
      button: true,
      label: 'Pièce ${placed.partLabel}${allPainted ? ', peinte' : ''}',
      child: GestureDetector(
        onTap: onTapLabel,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: labelFill,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: highlighted ? AppColors.accent : labelBorder,
              width: highlighted ? 2 : 1,
            ),
          ),
          child: Text(
            allPainted ? '${placed.partLabel} ✓' : placed.partLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: labelText,
            ),
          ),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IgnorePointer(
          child: CustomPaint(
            size: Size(width, boxHeight),
            painter: _LeaderPainter(from: anchor, to: centre),
          ),
        ),
        Positioned(
          left: leftward ? null : centre.dx - dot / 2 - 2,
          right: leftward ? width - centre.dx - dot / 2 - 2 : null,
          top: centre.dy - dot / 2 - 2,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: leftward ? TextDirection.rtl : TextDirection.ltr,
            children: [
              for (final colour in colours)
                if (looks[colour.swatchId] case final look?) ...[
                  _ColourDot(
                    look: look,
                    painted: colour.isPainted,
                    highlighted: highlighted,
                    partLabel: placed.partLabel,
                    onTap: () => onTapColour(colour),
                  ),
                  const SizedBox(width: gap),
                ],
              label,
            ],
          ),
        ),
      ],
    );
  }
}

/// One colour of a placed part: numbered dot, check mark when painted.
class _ColourDot extends StatelessWidget {
  const _ColourDot({
    required this.look,
    required this.painted,
    required this.highlighted,
    required this.partLabel,
    required this.onTap,
  });

  final SwatchLook look;
  final bool painted;
  final bool highlighted;
  final String partLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'Couleur ${look.number} sur $partLabel'
          '${painted ? ', peinte' : ''}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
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
              SwatchDot(
                number: look.number,
                color: look.color,
                size: _PlacedMark.dot,
              ),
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
                    child: const Icon(
                      Icons.check,
                      size: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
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
