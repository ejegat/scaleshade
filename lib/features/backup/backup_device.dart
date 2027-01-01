import 'dart:io';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'backup_errors.dart';

/// What a backup asks of Android. The tests replace it.
class BackupDevice {
  const BackupDevice();

  /// Served by `MainActivity.kt`.
  static const _channel = MethodChannel('fr.gaelic.scaleshade/backup');

  /// Free space where the backup is written; null when unknown.
  Future<int?> freeBytes() async {
    try {
      return await _channel.invokeMethod<int>('freeBytes');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Lets Eric choose a folder and copies [file] there piece by piece
  /// (`file_picker` would hold it whole in memory). False when Eric gave up.
  Future<bool> save(File file) async {
    try {
      final saved = await _channel.invokeMethod<bool>('save', {
        'path': file.path,
        'name': file.uri.pathSegments.last,
      });
      return saved ?? false;
    } on PlatformException catch (e) {
      if (e.code == 'no_space') throw const BackupNoSpace();
      rethrow;
    }
  }

  /// Opens the Android share menu. False when Eric closed it.
  Future<bool> share(File file) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/zip')],
        subject: 'Sauvegarde ScaleShade',
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }
}
