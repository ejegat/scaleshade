import 'dart:convert';
import 'dart:io';

/// How a backup left the app. Stored by name.
enum BackupDelivery { saved, shared }

/// The last backup that was saved or shared.
typedef LastBackup = ({DateTime at, BackupDelivery delivery});

/// Remembers the last backup in a small file of its own: in the database, a
/// restore would overwrite it (docs/specs_sauvegarde.md §9).
class BackupLog {
  BackupLog(Directory root) : _file = File('${root.path}/backup_log.json');

  final File _file;

  /// Null when there is none, or when the file cannot be read.
  Future<LastBackup?> read() async {
    try {
      final json = jsonDecode(await _file.readAsString());
      return (
        at: DateTime.parse(json['at'] as String),
        delivery: BackupDelivery.values.byName(json['delivery'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(LastBackup last) async {
    final partial = File('${_file.path}.partial');
    await partial.writeAsString(
      jsonEncode({
        'at': last.at.toIso8601String(),
        'delivery': last.delivery.name,
      }),
      flush: true,
    );
    await partial.rename(_file.path);
  }
}

/// "aujourd’hui à 14:10, partagée", "hier, enregistrée", "il y a 12 jours…".
String lastBackupText(LastBackup? last, DateTime now) {
  if (last == null) return 'aucune pour l’instant';
  final at = last.at;
  // Calendar days, free of the daylight saving hour.
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  final hour = at.hour.toString().padLeft(2, '0');
  final minute = at.minute.toString().padLeft(2, '0');
  final when = switch (days) {
    <= 0 => 'aujourd’hui à $hour:$minute',
    1 => 'hier à $hour:$minute',
    _ => 'il y a $days jours',
  };
  return switch (last.delivery) {
    BackupDelivery.saved => '$when, enregistrée',
    BackupDelivery.shared => '$when, partagée',
  };
}
