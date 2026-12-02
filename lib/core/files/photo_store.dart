import 'dart:io';
import 'dart:typed_data';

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
      // Enough to recognise a box, without filling the tablet.
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (picked == null) return null;
    return _copy(picked, folder);
  }

  Future<String> _copy(XFile picked, String folder) async {
    final dot = picked.name.lastIndexOf('.');
    final extension = dot < 0 ? '.jpg' : picked.name.substring(dot);
    final relative = _newPath(folder, extension);
    await Directory('${root.path}/$folder').create(recursive: true);
    await File(picked.path).copy(fileOf(relative).path);
    return relative;
  }

  /// Saves image bytes (a rendered PDF page, a cropped page) into [folder].
  Future<String> saveBytes(
    Uint8List bytes, {
    required String folder,
    String extension = '.jpg',
  }) async {
    final relative = _newPath(folder, extension);
    await Directory('${root.path}/$folder').create(recursive: true);
    await fileOf(relative).writeAsBytes(bytes, flush: true);
    return relative;
  }

  /// Copies a stored photo into [folder]; returns the copy's relative path.
  Future<String> copy(String relativePath, {required String folder}) async {
    final dot = relativePath.lastIndexOf('.');
    final copy = _newPath(
      folder,
      dot < 0 ? '.jpg' : relativePath.substring(dot),
    );
    await Directory('${root.path}/$folder').create(recursive: true);
    await fileOf(relativePath).copy(fileOf(copy).path);
    return copy;
  }

  int _counter = 0;

  String _newPath(String folder, String extension) =>
      '$folder/${DateTime.now().microsecondsSinceEpoch}_${_counter++}'
      '$extension';

  /// Deletes a stored photo; does nothing when [relativePath] is null or the
  /// file is already gone.
  Future<void> delete(String? relativePath) async {
    if (relativePath == null) return;
    final file = fileOf(relativePath);
    if (await file.exists()) await file.delete();
  }

  /// Deletes a whole folder of photos (a kit's manual pages).
  Future<void> deleteFolder(String relativePath) async {
    final dir = Directory('${root.path}/$relativePath');
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}

/// Tests replace it with a store in a temporary folder.
final photoStoreProvider = FutureProvider<PhotoStore>(
  (ref) async => PhotoStore(await getApplicationDocumentsDirectory()),
);
