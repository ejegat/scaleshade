import 'dart:io';

/// Eric stopped the backup.
class BackupCancelled implements Exception {
  const BackupCancelled();
}

/// The file read back is not a complete backup.
class BackupDamaged implements Exception {
  const BackupDamaged(this.reason);

  /// For the tests and the logs; Eric reads [backupErrorText].
  final String reason;

  @override
  String toString() => 'BackupDamaged: $reason';
}

/// The chosen file was not made by ScaleShade, or is cut before its list of
/// files.
class NotABackup extends BackupDamaged {
  const NotABackup(super.reason);
}

/// The backup comes from a newer version of the app.
class BackupTooRecent implements Exception {
  const BackupTooRecent();
}

/// Not enough free space; [missingBytes] is null when the disk filled up
/// while writing.
class BackupNoSpace implements Exception {
  const BackupNoSpace([this.missingBytes]);

  final int? missingBytes;
}

/// Whether [error] says the disk is full: from the file system (ENOSPC), or
/// from SQLite (SQLITE_FULL, whose type is lost across drift's isolate).
bool isDiskFull(Object error) => switch (error) {
  BackupNoSpace() => true,
  FileSystemException(:final osError?) => osError.errorCode == 28,
  _ => '$error'.contains('disk is full'),
};

/// "62 Mo", "0,6 Mo" under 10 Mo.
String megabytes(int bytes) {
  final mb = bytes / 1000000;
  return mb >= 10
      ? '${mb.round()} Mo'
      : '${mb.toStringAsFixed(1).replaceAll('.', ',')} Mo';
}

/// What went wrong and what to do, for Eric.
String backupErrorText(Object error) => switch (error) {
  BackupNoSpace(:final missingBytes?) =>
    'Il manque environ ${megabytes(missingBytes)} sur la tablette. '
        'Libérez de la place, puis recommencez.',
  _ when isDiskFull(error) =>
    'La tablette est pleine : la sauvegarde n’a pas été faite. '
        'Libérez de la place, puis recommencez.',
  BackupDamaged() =>
    'Le fichier écrit est incomplet ou abîmé : il a été effacé. '
        'Recommencez la sauvegarde.',
  _ => 'La sauvegarde a échoué : $error',
};

/// Why a restore was refused or stopped. In every case the data are as they
/// were.
String restoreErrorText(Object error) => switch (error) {
  NotABackup() =>
    'Ce fichier n’est pas une sauvegarde ScaleShade, ou il est incomplet.',
  BackupTooRecent() =>
    'Sauvegarde faite avec une version plus récente : mettez d’abord l’appli '
        'à jour.',
  BackupDamaged() => 'Sauvegarde abîmée : rien n’a été changé.',
  BackupNoSpace(:final missingBytes?) =>
    'Il manque environ ${megabytes(missingBytes)} sur la tablette : rien n’a '
        'été changé.',
  _ when isDiskFull(error) => 'La tablette est pleine : rien n’a été changé.',
  _ => 'La restauration a échoué, rien n’a été changé : $error',
};
