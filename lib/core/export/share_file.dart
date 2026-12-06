import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Writes [bytes] as [fileName] in the app's temporary folder and opens the
/// Android share menu (mail, Bluetooth, Drive…).
Future<void> shareFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  String? subject,
}) async {
  final folder = await getTemporaryDirectory();
  final file = File('${folder.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: mimeType)],
      subject: subject,
    ),
  );
}
