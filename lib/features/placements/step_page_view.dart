import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show ColourMark, ManualPage, PlacementLabel, StepLink, StepZone;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/swatch_dot.dart';
import '../../core/widgets/zoom_scope.dart';
import '../manual/annotations.dart';
import '../manual/notes.dart';
import 'decal_keypad.dart';
import 'decal_repository.dart';
import 'placement_repository.dart';

/// Number and colour of a palette swatch, as drawn on the page.
typedef SwatchLook = ({String number, int? color});

/// A step reference as drawn on the page (ergonomics lot 7): « ↩ 8 », and
/// whether it is to check (the step taken up no longer comes before).
typedef StepLinkLook = ({StepLink link, String label, bool toCheck});

/// A decal placement as drawn on the page (brick 10b): its diamond, and
/// « posé ét. 5 » for a marker of a marking page linked to a step.
typedef DecalLook = ({PlacedDecal decal, String? note});

/// The part of a manual page covered by one step (its zone), with the
/// parts placed on it and their colours, and the colour marks boxed on it.
/// Two fingers zoom; a tap gives the point as a fraction of the whole page,
/// so placements stay valid whatever the zone. Placed parts keep their size
/// on screen when zoomed; colour mark outlines follow the page. Eric's notes
/// cover the whole page too; with [notes], the stylus writes them and
/// nothing else answers a touch.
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
    this.onTapLabel,
    this.marks = const [],
    this.onTapMark,
    this.links = const [],
    this.onTapLink,
    this.decals = const [],
    this.onTapDecal,
    this.highlightedDecalId,
    this.strokes = const [],
    this.backStrokes = const [],
    this.backFaded = false,
    this.notes,
    this.highlightedId,
    this.highlightedMarkId,
    this.highlightedLinkId,
    this.compact = false,
    this.showOverlays = true,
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

  /// Another printed reference of a placed part touched; null to treat it
  /// as the part's reference.
  final void Function(PlacedPart, PlacementLabel)? onTapLabel;

  /// Colour marks of this step on this page.
  final List<ColourMark> marks;
  final ValueChanged<ColourMark>? onTapMark;

  /// Step references of this step on this page: their box follows the page,
  /// their « ↩ 8 » keeps its size on screen.
  final List<StepLinkLook> links;
  final ValueChanged<StepLink>? onTapLink;

  /// Decals of this step on this page: their box follows the page, their
  /// diamond keeps its size on screen.
  final List<DecalLook> decals;
  final ValueChanged<PlacedDecal>? onTapDecal;

  /// Decal placement being moved.
  final int? highlightedDecalId;

  /// Smaller, half-transparent placed parts, so the printed page stays
  /// readable while Eric enters the step (placement screen).
  final bool compact;

  /// False to show the bare page.
  final bool showOverlays;

  /// Eric's notes on the page; empty to hide them.
  final List<Stroke> strokes;

  /// The other layer of notes, under [strokes] and never written here: the
  /// original's in a variant, or the reverse (brick 9b). [backFaded] keeps
  /// it in the background.
  final List<Stroke> backStrokes;
  final bool backFaded;

  /// Tool of the notes being written; null when the stylus places parts.
  final NotesInput? notes;

  /// Placed part drawn with an outline (being moved).
  final int? highlightedId;

  /// Colour mark or step reference being moved (« Déplacer »).
  final int? highlightedMarkId;
  final int? highlightedLinkId;

  /// Each mark once, with its colours: several in a variant until it is
  /// shared out.
  Map<ColourMark, List<int>> get _marksById {
    final first = <int, ColourMark>{};
    final byMark = <ColourMark, List<int>>{};
    for (final m in marks) {
      byMark
          .putIfAbsent(first.putIfAbsent(m.id, () => m), () => [])
          .add(m.swatchId);
    }
    return byMark;
  }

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
        return ZoomableView(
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
    final writing = notes != null;
    final overlays = [
      for (final MapEntry(key: mark, value: ids) in _marksById.entries)
        _MarkBox.positioned(
          mark: mark,
          size: size,
          badges: ids.length,
          child: _MarkBox(
            looks: [for (final id in ids) ?looks[id]],
            highlighted: mark.id == highlightedMarkId,
            onTap: onTapMark == null ? null : () => onTapMark!(mark),
          ),
        ),
      for (final look in links)
        _LinkFrame.positioned(
          link: look.link,
          size: size,
          child: _LinkFrame(
            highlighted: look.link.id == highlightedLinkId,
            onTap: onTapLink == null ? null : () => onTapLink!(look.link),
          ),
        ),
      for (final look in decals)
        _LinkFrame.positionedBox(
          box: look.decal.box,
          size: size,
          child: _LinkFrame(
            colour: look.decal.linked
                ? AppColors.textSecondary
                : AppColors.text,
            highlighted: look.decal.id == highlightedDecalId,
            onTap: onTapDecal == null ? null : () => onTapDecal!(look.decal),
          ),
        ),
      // Placed parts keep their size on screen whatever the zoom: only
      // their anchor follows the page (counter-scale 1 / zoom).
      Positioned.fill(
        child: Builder(
          builder: (context) => _placedLayer(
            size,
            (compact ? _PlacedMark.compactScale : 1) / ZoomScope.of(context),
          ),
        ),
      ),
      // « ↩ 8 » keeps its size on screen; its corner follows the page.
      if (links.isNotEmpty)
        Positioned.fill(
          child: Builder(
            builder: (context) => _linkBadges(size, 1 / ZoomScope.of(context)),
          ),
        ),
      // Decal diamonds too.
      if (decals.isNotEmpty)
        Positioned.fill(
          child: Builder(
            builder: (context) =>
                _decalBadges(size, (compact ? 0.8 : 1) / ZoomScope.of(context)),
          ),
        ),
    ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: writing
          ? null
          : (details) => onTapPage(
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
          if (backStrokes.isNotEmpty)
            Positioned.fill(
              child: Opacity(
                opacity: backFaded ? 0.4 : 1,
                child: NotesLayer(strokes: backStrokes),
              ),
            ),
          if (strokes.isNotEmpty || writing)
            Positioned.fill(
              child: NotesLayer(strokes: strokes, input: notes),
            ),
          // While writing, a touch on a swatch goes to the notes.
          if (showOverlays)
            if (writing)
              Positioned.fill(
                child: IgnorePointer(
                  child: Stack(clipBehavior: Clip.none, children: overlays),
                ),
              )
            else
              ...overlays,
        ],
      ),
    );
  }

  /// The « ↩ 8 » of the step references, at [scale] of their full size,
  /// above the top right corner of their box.
  Widget _linkBadges(Size size, double scale) {
    final zoneRect = Rect.fromLTWH(
      zone.left * size.width,
      zone.top * size.height,
      zone.width * size.width,
      zone.height * size.height,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final look in links)
          Positioned.fromRect(
            rect:
                linkBadgeOrigin(
                  box: Rect.fromLTWH(
                    look.link.left * size.width,
                    look.link.top * size.height,
                    look.link.width * size.width,
                    look.link.height * size.height,
                  ),
                  visible: zoneRect,
                  badge:
                      const Size(_LinkBadge.width, _LinkBadge.height) * scale,
                ) &
                const Size(_LinkBadge.width, _LinkBadge.height) * scale,
            child: FittedBox(
              fit: BoxFit.fill,
              child: _LinkBadge(
                label: look.label,
                toCheck: look.toCheck,
                onTap: onTapLink == null ? null : () => onTapLink!(look.link),
              ),
            ),
          ),
      ],
    );
  }

  /// The diamonds of the decals, at [scale] of their full size, above the
  /// top right corner of their box (as « ↩ 8 »).
  Widget _decalBadges(Size size, double scale) {
    final zoneRect = Rect.fromLTWH(
      zone.left * size.width,
      zone.top * size.height,
      zone.width * size.width,
      zone.height * size.height,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final look in decals)
          if (_DecalBadge.sizeOf(look) * scale case final badge)
            Positioned.fromRect(
              rect:
                  linkBadgeOrigin(
                    box: Rect.fromLTWH(
                      look.decal.placement.left * size.width,
                      look.decal.placement.top * size.height,
                      look.decal.placement.width * size.width,
                      look.decal.placement.height * size.height,
                    ),
                    visible: zoneRect,
                    badge: badge,
                  ) &
                  badge,
              child: FittedBox(
                fit: BoxFit.fill,
                child: _DecalBadge(
                  look: look,
                  highlighted: look.decal.id == highlightedDecalId,
                  onTap: onTapDecal == null
                      ? null
                      : () => onTapDecal!(look.decal),
                ),
              ),
            ),
      ],
    );
  }

  /// Other references and placed parts, drawn at [scale] of their full size.
  Widget _placedLayer(Size size, double scale) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final placed in placements)
          for (final label in placed.labels)
            _OtherLabel.positioned(
              x: label.x,
              y: label.y,
              size: size,
              scale: scale,
              child: _OtherLabel(
                partLabel: placed.partLabel,
                leftward: label.x > 0.85,
                onTap: () {
                  if (onTapLabel case final onLabel?) {
                    onLabel(placed, label);
                  } else if (onTapPart case final onPart?) {
                    onPart(placed);
                  } else if (placed.swatches case [final first, ...]) {
                    onTapPlacement(first);
                  }
                },
              ),
            ),
        for (final placed in placements)
          _PlacedMark.positioned(
            placed: placed,
            size: size,
            scale: scale,
            child: _PlacedMark(
              compact: compact,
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
    this.compact = false,
  });

  /// Size of a compact placed part, relative to the full one.
  static const double compactScale = 0.6;

  static const double dot = 32;
  static const double gap = 4;
  static const double boxHeight = 64;

  /// Offset of the first dot centre from the anchor.
  static const double reach = 30;

  /// Room for the part reference.
  static const double labelWidth = 90;

  static double widthOf(PlacedPart placed) =>
      reach + dot / 2 + placed.colours.length * (dot + gap) + labelWidth;

  /// Positions the box so that its anchor is on the placed part's point,
  /// drawn at [scale] of its full size.
  static Widget positioned({
    required PlacedPart placed,
    required Size size,
    required _PlacedMark child,
    double scale = 1,
  }) {
    final x = placed.placement.x * size.width;
    final y = placed.placement.y * size.height;
    final width = widthOf(placed);
    return Positioned(
      left: child.leftward ? x - width * scale : x,
      top: y - boxHeight * scale,
      width: width * scale,
      height: boxHeight * scale,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(width: width, height: boxHeight, child: child),
      ),
    );
  }

  final PlacedPart placed;
  final Map<int, SwatchLook> looks;
  final bool leftward;
  final bool highlighted;
  final ValueChanged<PlacedSwatch> onTapColour;
  final VoidCallback onTapLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mark = _build();
    // Half-transparent: the printed page shows through.
    return compact ? Opacity(opacity: 0.8, child: mark) : mark;
  }

  Widget _build() {
    final width = widthOf(placed);
    final colours = placed.swatches;
    final allPainted = colours.isNotEmpty && colours.every((c) => c.isPainted);
    // Anchor at the bottom corner of the box, on the placed part's point.
    final anchor = Offset(leftward ? width : 0, boxHeight);
    final centre = anchor + Offset(leftward ? -reach : reach, -reach);
    final (labelFill, labelText, labelBorder) = allPainted
        ? (AppColors.inStock, AppColors.inStockText, AppColors.inStockText)
        : placed.toShare || placed.toCheck
        ? (AppColors.toCheck, AppColors.toCheckText, AppColors.toCheckText)
        : (AppColors.surface, AppColors.text, AppColors.border);
    final label = Semantics(
      button: true,
      label:
          'Pièce ${placed.partLabel}${allPainted ? ', peinte' : ''}'
          '${placed.toShare ? ', à répartir' : ''}'
          '${compact && placed.retouched ? ', retouchée' : ''}',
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                allPainted
                    ? '${placed.partLabel} ✓'
                    : placed.toShare
                    ? '${placed.partLabel} ?'
                    : placed.partLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: labelText,
                ),
              ),
              if (compact && placed.retouched) ...[
                const SizedBox(width: 3),
                Icon(Icons.edit, size: 12, color: labelText),
              ],
            ],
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

/// Another print of a placed part's reference ("A7" drawn twice in the
/// step): a small anchor on it and the reference beside it, dashed, without
/// colours (they are on the placed part).
class _OtherLabel extends StatelessWidget {
  const _OtherLabel({
    required this.partLabel,
    required this.leftward,
    required this.onTap,
  });

  static const double width = 90;
  static const double height = 40;
  static const double reach = 18;

  static Widget positioned({
    required double x,
    required double y,
    required Size size,
    required _OtherLabel child,
    double scale = 1,
  }) {
    final px = x * size.width;
    final py = y * size.height;
    return Positioned(
      left: child.leftward ? px - width * scale : px,
      top: py - height * scale,
      width: width * scale,
      height: height * scale,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(width: width, height: height, child: child),
      ),
    );
  }

  final String partLabel;
  final bool leftward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final anchor = Offset(leftward ? width : 0, height);
    final end = anchor + Offset(leftward ? -reach : reach, -reach);
    return Opacity(
      opacity: 0.85,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IgnorePointer(
            child: CustomPaint(
              size: const Size(width, height),
              painter: _LeaderPainter(from: anchor, to: end),
            ),
          ),
          Positioned(
            left: leftward ? null : end.dx,
            right: leftward ? width - end.dx : null,
            top: end.dy - 12,
            child: Semantics(
              button: true,
              label: 'Autre repère de la pièce $partLabel',
              child: GestureDetector(
                onTap: onTap,
                behavior: HitTestBehavior.opaque,
                child: CustomPaint(
                  painter: const _DashedBorderPainter(),
                  child: Container(
                    color: AppColors.surface.withValues(alpha: 0.9),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      partLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A thin dashed outline: what only points to another part of the page.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const dash = 3.0;
    void line(Offset a, Offset b) {
      final length = (b - a).distance;
      final step = (b - a) / length;
      for (var d = 0.0; d < length; d += dash * 2) {
        canvas.drawLine(
          a + step * d,
          a + step * (d + dash).clamp(0, length),
          paint,
        );
      }
    }

    final r = Offset.zero & size;
    line(r.topLeft, r.topRight);
    line(r.topRight, r.bottomRight);
    line(r.bottomRight, r.bottomLeft);
    line(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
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

/// A colour mark: a thin outline in the paint's colour around the printed
/// marker, never a fill, so the marker stays readable; its swatch number
/// sits small at the top right corner.
class _MarkBox extends StatelessWidget {
  const _MarkBox({
    required this.looks,
    required this.onTap,
    this.highlighted = false,
  });

  /// Room around the box that still catches a touch.
  static const double margin = 8;
  static const double badge = 16;

  static Widget positioned({
    required ColourMark mark,
    required Size size,
    required _MarkBox child,
    int badges = 1,
  }) {
    // The number of each colour sits on the corner, side by side.
    final extra = (badges - 1) * badge;
    return Positioned(
      left: mark.left * size.width - margin,
      top: mark.top * size.height - margin - badge / 2,
      width: mark.width * size.width + 2 * margin + badge / 2 + extra,
      height: mark.height * size.height + 2 * margin + badge / 2,
      child: child,
    );
  }

  /// One colour, or all those it can take until it is shared out.
  final List<SwatchLook> looks;
  final VoidCallback? onTap;

  /// Being moved: outlined in orange, as a placed part.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final several = looks.length > 1;
    final only = several ? null : looks.firstOrNull?.color;
    final paint = only == null ? null : Color(only);
    // A white or very light paint would vanish in its white halo.
    final colour = highlighted
        ? AppColors.accent
        : several
        ? AppColors.toCheckText
        : paint == null || paint.computeLuminance() > 0.8
        ? AppColors.textSecondary
        : paint;
    return Semantics(
      button: onTap != null,
      label:
          'Repère de la couleur '
          '${[for (final l in looks) l.number].join(' ou ')}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.translucent,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: margin,
              top: margin + badge / 2,
              right:
                  margin + badge / 2 + (several ? looks.length - 1 : 0) * badge,
              bottom: margin,
              child: IgnorePointer(
                child: CustomPaint(painter: _OutlinePainter(colour)),
              ),
            ),
            for (final (i, look) in looks.reversed.indexed)
              Positioned(
                right: i * badge,
                top: 0,
                child: Opacity(
                  opacity: 0.85,
                  child: SwatchDot(
                    number: look.number,
                    color: look.color,
                    size: badge,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Box of a step reference (ergonomics lot 7): an ink outline at the scale
/// of the page, around the printed circled number.
class _LinkFrame extends StatelessWidget {
  const _LinkFrame({
    required this.onTap,
    this.highlighted = false,
    this.colour = AppColors.text,
  });

  static const double margin = 8;

  /// Positions a frame around [box] (fractions of the page).
  static Widget positionedBox({
    required ({double left, double top, double width, double height}) box,
    required Size size,
    required _LinkFrame child,
  }) {
    return Positioned(
      left: box.left * size.width - margin,
      top: box.top * size.height - margin,
      width: box.width * size.width + 2 * margin,
      height: box.height * size.height + 2 * margin,
      child: child,
    );
  }

  static Widget positioned({
    required StepLink link,
    required Size size,
    required _LinkFrame child,
  }) {
    return Positioned(
      left: link.left * size.width - margin,
      top: link.top * size.height - margin,
      width: link.width * size.width + 2 * margin,
      height: link.height * size.height + 2 * margin,
      child: child,
    );
  }

  final VoidCallback? onTap;
  final bool highlighted;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.all(margin),
        child: IgnorePointer(
          child: CustomPaint(
            painter: _OutlinePainter(highlighted ? AppColors.accent : colour),
          ),
        ),
      ),
    );
  }
}

/// « ↩ 8 »: ink block, white figures (charte « Nuancier »); « à vérifier »
/// colours when the step taken up no longer comes before.
/// Where the « ↩ 8 » of a step reference goes, of size [badge], for a
/// reference boxed in [box]: above its top right corner, else below it, else
/// on its left, and always inside [visible] (the step's zone; what is
/// outside is cut off). A printed reference can sit on the zone's edge.
Offset linkBadgeOrigin({
  required Rect box,
  required Rect visible,
  required Size badge,
}) {
  var left = box.right;
  var top = box.top - badge.height;
  if (top < visible.top) top = box.bottom;
  if (left + badge.width > visible.right) left = box.left - badge.width;
  double fit(double v, double min, double max) =>
      max < min ? min : v.clamp(min, max);
  return Offset(
    fit(left, visible.left, visible.right - badge.width),
    fit(top, visible.top, visible.bottom - badge.height),
  );
}

class _LinkBadge extends StatelessWidget {
  const _LinkBadge({
    required this.label,
    required this.toCheck,
    required this.onTap,
  });

  static const double height = 26;
  static const double width = 52;

  final String label;
  final bool toCheck;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: 'Renvoi $label',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: 0.9,
          child: Container(
            height: height,
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: toCheck ? AppColors.toCheck : AppColors.text,
              borderRadius: BorderRadius.circular(4),
              border: toCheck ? Border.all(color: AppColors.toCheckText) : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: toCheck ? AppColors.toCheckText : AppColors.surface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A decal on the page: its diamond, and « posé ét. 5 » beside it for a
/// marker linked to a step placement (greyed).
class _DecalBadge extends StatelessWidget {
  const _DecalBadge({
    required this.look,
    required this.highlighted,
    required this.onTap,
  });

  static const double diamond = 34;
  static const double noteWidth = 76;

  static Size sizeOf(DecalLook look) =>
      Size(diamond + (look.note == null ? 0 : noteWidth), diamond);

  final DecalLook look;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final size = sizeOf(look);
    return Semantics(
      button: onTap != null,
      label:
          'Décalque ${look.decal.number}'
          '${look.note == null ? '' : ', ${look.note}'}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Row(
            children: [
              DecalDiamond(
                number: look.decal.number,
                size: diamond,
                greyed: look.note != null,
                highlighted: highlighted,
              ),
              if (look.note case final note?)
                Container(
                  width: noteWidth - 4,
                  margin: const EdgeInsets.only(left: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  color: AppColors.surface.withValues(alpha: 0.9),
                  child: Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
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

/// Outline of a colour mark, with a white halo to read on black lines.
class _OutlinePainter extends CustomPainter {
  const _OutlinePainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).inflate(1.5);
    canvas
      ..drawRect(
        rect,
        Paint()
          ..color = AppColors.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      )
      ..drawRect(
        rect,
        Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_OutlinePainter old) => old.colour != colour;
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
