import 'dart:convert';

/// Names inside a backup file (docs/specs_sauvegarde.md §4).
///
/// ```text
/// manifest.json          what the backup holds
/// scaleshade.sqlite      clean copy of the database
/// files/<relative path>  images named by the database
/// ```
const manifestEntry = 'manifest.json';
const databaseEntry = 'scaleshade.sqlite';
const imagesPrefix = 'files/';

/// The folders images are stored in, under the app's private folder. A new
/// one must be added here, or its images cannot be saved nor restored.
const imageFolders = ['manual_pages', 'kit_photos'];

/// Whether [name] may be an entry of a backup: the database, or an image
/// that stays inside its folder wherever it is extracted.
bool isSafeEntry(String name) {
  if (name == databaseEntry) return true;
  if (!name.startsWith(imagesPrefix) || name.contains(r'\')) return false;
  final parts = name.substring(imagesPrefix.length).split('/');
  return parts.length > 1 &&
      imageFolders.contains(parts.first) &&
      parts.every((part) => part.isNotEmpty && part != '.' && part != '..');
}

/// Version of the layout above.
const backupFormat = 1;

/// What the data holds, shown to Eric.
typedef BackupCounts = ({int kits, int pages, int pots});

/// An image the database names but that is not on the tablet, with the kit
/// it belongs to.
typedef MissingImage = ({String path, String kit});

/// The `manifest.json` of a backup.
class BackupManifest {
  const BackupManifest({
    required this.appBuild,
    required this.schemaVersion,
    required this.createdAt,
    required this.counts,
    required this.files,
    required this.missing,
    this.format = backupFormat,
  });

  /// Throws a [FormatException] when [text] is not a ScaleShade manifest.
  factory BackupManifest.parse(String text) {
    try {
      final json = jsonDecode(text) as Map<String, Object?>;
      final counts = json['counts']! as Map<String, Object?>;
      return BackupManifest(
        format: json['format']! as int,
        appBuild: json['appBuild']! as int,
        schemaVersion: json['schemaVersion']! as int,
        createdAt: DateTime.parse(json['createdAt']! as String),
        counts: (
          kits: counts['kits']! as int,
          pages: counts['pages']! as int,
          pots: counts['pots']! as int,
        ),
        files: {
          for (final file in json['files']! as List<Object?>)
            (file! as Map<String, Object?>)['path']! as String:
                (file as Map<String, Object?>)['size']! as int,
        },
        missing: [
          for (final image in json['missing']! as List<Object?>)
            (
              path: (image! as Map<String, Object?>)['path']! as String,
              kit: (image as Map<String, Object?>)['kit']! as String,
            ),
        ],
      );
    } on TypeError {
      throw const FormatException('not a ScaleShade manifest');
    }
  }

  final int format;
  final int appBuild;

  /// Version of the saved database (`user_version`).
  final int schemaVersion;
  final DateTime createdAt;
  final BackupCounts counts;

  /// Size in bytes of every entry, by its name in the .zip.
  final Map<String, int> files;
  final List<MissingImage> missing;

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'format': format,
    'appBuild': appBuild,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toIso8601String(),
    'counts': {'kits': counts.kits, 'pages': counts.pages, 'pots': counts.pots},
    'files': [
      for (final MapEntry(:key, :value) in files.entries)
        {'path': key, 'size': value},
    ],
    'missing': [
      for (final (:path, :kit) in missing) {'path': path, 'kit': kit},
    ],
  });
}
