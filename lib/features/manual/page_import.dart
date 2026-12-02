import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdfx/pdfx.dart';

import '../../core/files/photo_store.dart';
import 'manual_repository.dart';
import 'page_images.dart';

/// Reports import progress, e.g. "Page 3 sur 12".
typedef ProgressCallback = void Function(String message);

/// Adds manual pages from the camera (one photo) or the gallery (several,
/// in the order picked). Returns the number of pages added.
Future<int> importPhotos({
  required ImageSource source,
  required int kitId,
  required PhotoStore store,
  required ManualRepository repo,
  required ProgressCallback onProgress,
}) async {
  final picker = ImagePicker();
  // The picker already shrinks the photo a little; normalizePage finishes.
  const side = maxPageSide * 1.0;
  final files = source == ImageSource.camera
      ? [
          ?await picker.pickImage(
            source: ImageSource.camera,
            maxWidth: side,
            maxHeight: side,
          ),
        ]
      : await picker.pickMultiImage(maxWidth: side, maxHeight: side);
  if (files.isEmpty) return 0;

  final pages = <({String path, int width, int height})>[];
  for (final (i, file) in files.indexed) {
    onProgress('Préparation de la page ${i + 1} sur ${files.length}…');
    final page = await normalizePage(await file.readAsBytes());
    final path = await store.saveBytes(page.bytes, folder: manualFolder(kitId));
    pages.add((path: path, width: page.width, height: page.height));
  }
  await repo.addPages(kitId, pages);
  return pages.length;
}

/// Adds one manual page per page of a PDF file chosen by Eric. Returns the
/// number of pages added (0 if cancelled).
Future<int> importPdf({
  required int kitId,
  required PhotoStore store,
  required ManualRepository repo,
  required ProgressCallback onProgress,
}) async {
  final picked = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf'],
  );
  if (picked.isEmpty) return 0;
  onProgress('Ouverture du PDF…');
  final document = await PdfDocument.openData(picked.first.readAsBytes());
  final pages = <({String path, int width, int height})>[];
  try {
    for (var number = 1; number <= document.pagesCount; number++) {
      onProgress('Page $number sur ${document.pagesCount}…');
      final page = await document.getPage(number);
      try {
        // Render the longest side at maxPageSide pixels.
        final scale =
            maxPageSide / (page.width > page.height ? page.width : page.height);
        final width = (page.width * scale).roundToDouble();
        final height = (page.height * scale).roundToDouble();
        final image = await page.render(
          width: width,
          height: height,
          format: PdfPageImageFormat.jpeg,
          backgroundColor: '#FFFFFF',
          quality: 88,
        );
        if (image == null) continue;
        final path = await store.saveBytes(
          image.bytes,
          folder: manualFolder(kitId),
        );
        pages.add((path: path, width: width.toInt(), height: height.toInt()));
      } finally {
        await page.close();
      }
    }
  } finally {
    await document.close();
  }
  await repo.addPages(kitId, pages);
  return pages.length;
}
