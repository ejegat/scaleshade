/// Stylus annotation layer of a manual page.
///
/// Stored as JSON in ManualPages.annotations:
/// `{"v":1,"strokes":[{"tool":"pen","color":4294198070,"width":0.003,
/// "points":[x1,y1,x2,y2,…]}]}`. Points and widths are fractions of the page
/// (0 to 1, width relative to the page width), so the layer fits any zoom.
library;

import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

enum StrokeTool { pen, highlighter }

class Stroke {
  const Stroke({
    required this.tool,
    required this.color,
    required this.width,
    required this.points,
  });

  final StrokeTool tool;

  /// ARGB colour.
  final int color;

  /// Line width as a fraction of the page width.
  final double width;

  /// Points as fractions of the page size.
  final List<Offset> points;

  Stroke withPoint(Offset point) => Stroke(
    tool: tool,
    color: color,
    width: width,
    points: [...points, point],
  );

  Map<String, Object> toJson() => {
    'tool': tool.name,
    'color': color,
    'width': width,
    'points': [
      for (final p in points) ...[_round(p.dx), _round(p.dy)],
    ],
  };

  static Stroke fromJson(Map<String, dynamic> json) {
    final raw = (json['points'] as List).cast<num>();
    return Stroke(
      tool: StrokeTool.values.byName(json['tool'] as String),
      color: json['color'] as int,
      width: (json['width'] as num).toDouble(),
      points: [
        for (var i = 0; i + 1 < raw.length; i += 2)
          Offset(raw[i].toDouble(), raw[i + 1].toDouble()),
      ],
    );
  }

  /// 5 decimals: 0.01 px precision on a 2400 px page, compact JSON.
  static double _round(double v) => (v * 100000).roundToDouble() / 100000;
}

/// Encodes strokes for the database; null when there are none.
String? encodeStrokes(List<Stroke> strokes) => strokes.isEmpty
    ? null
    : jsonEncode({
        'v': 1,
        'strokes': [for (final s in strokes) s.toJson()],
      });

/// Decodes strokes from the database; an unreadable layer gives no strokes
/// rather than a crash.
List<Stroke> decodeStrokes(String? json) {
  if (json == null || json.isEmpty) return const [];
  try {
    final data = jsonDecode(json) as Map<String, dynamic>;
    return [
      for (final s in data['strokes'] as List)
        Stroke.fromJson(s as Map<String, dynamic>),
    ];
  } on FormatException {
    return const [];
  } on TypeError {
    return const [];
  }
}

/// Strokes left after erasing around [point] (fractions of the page) with a
/// radius of [radius] (fraction of the page width). A stroke touched
/// anywhere is removed whole.
List<Stroke> eraseAt(
  List<Stroke> strokes,
  Offset point,
  double radius, {
  required double aspectRatio,
}) {
  // Compare distances in page-width units so the eraser is round.
  Offset scaled(Offset p) => Offset(p.dx, p.dy / aspectRatio);
  final target = scaled(point);
  bool touches(Stroke stroke) {
    final reach = radius + stroke.width / 2;
    final points = stroke.points.map(scaled).toList();
    if (points.length == 1) return (points.first - target).distance <= reach;
    for (var i = 0; i + 1 < points.length; i++) {
      if (_distanceToSegment(target, points[i], points[i + 1]) <= reach) {
        return true;
      }
    }
    return false;
  }

  return [
    for (final s in strokes)
      if (!touches(s)) s,
  ];
}

double _distanceToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final lengthSquared = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lengthSquared == 0) return (p - a).distance;
  final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / lengthSquared).clamp(
    0.0,
    1.0,
  );
  return (p - (a + ab * t)).distance;
}

/// Paints strokes over a page of [size] pixels on screen.
class StrokesPainter extends CustomPainter {
  StrokesPainter(this.strokes);

  final List<Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = Color(stroke.color)
        ..strokeWidth = max(1, stroke.width * size.width)
        ..style = PaintingStyle.stroke
        ..strokeCap = stroke.tool == StrokeTool.highlighter
            ? StrokeCap.square
            : StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final points = [
        for (final p in stroke.points)
          Offset(p.dx * size.width, p.dy * size.height),
      ];
      if (points.length == 1) {
        canvas.drawCircle(
          points.first,
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(StrokesPainter oldDelegate) =>
      !identical(oldDelegate.strokes, strokes);
}
