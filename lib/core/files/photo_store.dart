import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

/// Photos taken or picked in the app, copied into its private folder.
///
/// The database stores paths relative to that folder ("kit_photos/123.jpg")
/// so they stay valid if the folder moves (backup, restore).
class PhotoStore {
  PhotoStore(this.root);

  final Directory root;

  File fileOf(String relativePath) => File('${root.path}/$relativePath');

  /// Opens the camera or the gallery and copies the photo into [folder].
  /// Returns its relative path, or null if Eric cancelled.
  Future<String?> pick(ImageSource source, {required String folder}) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      // Enough to read a box or a manual, without filling the tablet.
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final dot = picked.name.lastIndexOf('.');
    final extension = dot < 0 ? '.jpg' : picked.name.substring(dot);
    final relative =
        '$folder/${DateTime.now().microsecondsSinceEpoch}$extension';
    await Directory('${root.path}/$folder').create(recursive: true);
    await File(picked.path).copy(fileOf(relative).path);
    return relative;
  }

  /// Deletes a stored photo; does nothing when [relativePath] is null or the
  /// file is already gone.
  Future<void> delete(String? relativePath) async {
    if (relativePath == null) return;
    final file = fileOf(relativePath);
    if (await file.exists()) await file.delete();
  }
}

/// Tests replace it with a store in a temporary folder.
final photoStoreProvider = FutureProvider<PhotoStore>(
  (ref) async => PhotoStore(await getApplicationDocumentsDirectory()),
);
