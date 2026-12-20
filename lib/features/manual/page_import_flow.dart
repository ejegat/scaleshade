/// Importing manual pages from the screen: where from (camera, gallery,
/// PDF), then the import with its progress. Used by the « Notice » tab and
/// by the marking notice of a decal sheet (brick 10d-2).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/files/photo_store.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/notice_bar.dart';
import 'manual_repository.dart';
import 'page_import.dart';

/// Where new pages come from.
enum PageSource { camera, gallery, pdf }

/// « Prendre une photo », « Choisir des photos », « Importer un PDF ».
Future<PageSource?> choosePageSource(BuildContext context) =>
    showModalBottomSheet<PageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, PageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir des photos'),
              subtitle: const Text('Dans l’ordre des pages'),
              onTap: () => Navigator.pop(context, PageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Importer un PDF'),
              onTap: () => Navigator.pop(context, PageSource.pdf),
            ),
          ],
        ),
      ),
    );

/// Imports pages from [source] at the end of [kitId]'s manual, showing the
/// progress once the picker has returned, then « 3 pages ajoutées ».
/// Returns the ids of the pages added.
Future<List<int>> runPageImport(
  BuildContext context,
  WidgetRef ref, {
  required int kitId,
  required PageSource source,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final store = await ref.read(photoStoreProvider.future);
  final repo = ref.read(manualRepositoryProvider);
  final progress = ValueNotifier('');
  var dialogOpen = false;
  void onProgress(String message) {
    progress.value = message;
    if (dialogOpen || !context.mounted) return;
    dialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: progress,
                  builder: (_, text, _) => Text(text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? message;
  var added = const <int>[];
  try {
    added = switch (source) {
      PageSource.pdf => await importPdf(
        kitId: kitId,
        store: store,
        repo: repo,
        onProgress: onProgress,
      ),
      _ => await importPhotos(
        source: source == PageSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        kitId: kitId,
        store: store,
        repo: repo,
        onProgress: onProgress,
      ),
    };
    if (added.isNotEmpty) {
      final n = added.length;
      message = '${plural(n, 'page')} ajoutée${n > 1 ? 's' : ''}';
    }
  } on Exception catch (e) {
    message = 'Import impossible : $e';
  } finally {
    if (dialogOpen) navigator.pop();
    progress.dispose();
  }
  if (message != null) messenger.showNotice(message);
  return added;
}
