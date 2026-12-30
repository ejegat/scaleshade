import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import '../../core/widgets/zoom_scope.dart';
import 'annotations.dart';
import 'notes.dart';

/// A manual page that can be zoomed with two fingers, with Eric's notes
/// shown over it, read only: notes are written on each step since lot 4
/// (placement screen and workbench).
class PageCanvas extends StatelessWidget {
  const PageCanvas({
    super.key,
    required this.page,
    required this.store,
    required this.strokes,
    this.variantStrokes = const [],
  });

  final ManualPage page;
  final PhotoStore store;
  final List<Stroke> strokes;

  /// Notes of the active variant, over the original's (brick 9b).
  final List<Stroke> variantStrokes;

  /// A page with an unknown size is shown as A4 portrait.
  double get _aspectRatio {
    final w = page.imageWidth;
    final h = page.imageHeight;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Largest page size that fits, keeping the page proportions.
        var width = constraints.maxWidth;
        var height = width / _aspectRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * _aspectRatio;
        }
        return ZoomableView(
          maxScale: 6,
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    store.fileOf(page.imagePath),
                    fit: BoxFit.fill,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: Colors.white,
                      child: Center(child: Icon(Icons.broken_image_outlined)),
                    ),
                  ),
                  if (strokes.isNotEmpty) NotesLayer(strokes: strokes),
                  if (variantStrokes.isNotEmpty)
                    NotesLayer(strokes: variantStrokes),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
