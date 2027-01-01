/// Replaces the app's data (database and images) without ever losing the
/// present ones (lot 18b, docs/specs_sauvegarde.md §6.3).
///
/// Everything here is a move inside the app's private folder, so nothing is
/// copied and every step is either done or not done:
///
/// ```text
/// restore_staging/      the restored data, complete before the swap starts
/// before_restore/       the data of before, until Eric confirms
/// discarded/            on its way out
/// restore_journal.json  the witness: a swap is under way
/// ```
library;

import 'dart:convert';
import 'dart:io';

import 'backup_manifest.dart';

/// What makes up the app's data, in its private folder.
const dataItems = [
  databaseEntry,
  '$databaseEntry-wal',
  '$databaseEntry-shm',
  '$databaseEntry-journal',
  ...imageFolders,
];

Directory stagingFolder(Directory root) =>
    Directory('${root.path}/restore_staging');
Directory _before(Directory root) => Directory('${root.path}/before_restore');
Directory _discarded(Directory root) => Directory('${root.path}/discarded');
File _journal(Directory root) => File('${root.path}/restore_journal.json');
File _mark(Directory folder) => File('${folder.path}/restored.json');

/// What an interrupted swap was doing.
enum SwapKind { restore, undo }

/// Called before every change on the disk; the tests cut the power there.
typedef SwapStep = void Function(String step);

void _noStep(String step) {}

/// Puts the data of [stagingFolder] in place and keeps the present ones in
/// `before_restore/`. The database must be closed. After an error, call
/// [recoverData].
void swapInRestored(
  Directory root, {
  required DateTime now,
  SwapStep onStep = _noStep,
}) {
  final before = _before(root);
  // Only one state of before is kept. Renamed first: half a folder must
  // never look like the whole of it.
  _throwAway(root, before, onStep);
  before.createSync();
  onStep('mark');
  _mark(
    before,
  ).writeAsStringSync(jsonEncode({'at': now.toIso8601String()}), flush: true);
  _swap(
    root,
    kind: SwapKind.restore,
    source: stagingFolder(root),
    aside: before,
    onStep: onStep,
  );
  _delete(stagingFolder(root), onStep);
}

/// « Revenir aux données d’avant »: the state kept by the last restore comes
/// back, the present one goes away. The database must be closed. After an
/// error, call [recoverData].
void swapBackBefore(Directory root, {SwapStep onStep = _noStep}) {
  final before = _before(root);
  final aside = _discarded(root);
  _delete(aside, onStep);
  aside.createSync();
  _swap(
    root,
    kind: SwapKind.undo,
    source: before,
    aside: aside,
    onStep: onStep,
  );
  _delete(before, onStep);
  _delete(aside, onStep);
}

/// « Tout est bon, libérer la place ».
void forgetBefore(Directory root, {SwapStep onStep = _noStep}) =>
    _throwAway(root, _before(root), onStep);

/// When the present data were restored, while the data of before are still
/// there; null otherwise.
DateTime? restoredAt(Directory root) {
  final before = _before(root);
  if (!File('${before.path}/$databaseEntry').existsSync()) return null;
  try {
    final json = jsonDecode(_mark(before).readAsStringSync()) as Map;
    return DateTime.parse(json['at'] as String);
  } catch (_) {
    // The data of before matter more than their date.
    return before.statSync().modified;
  }
}

/// Undoes a swap that did not finish, then clears what it left. Called at
/// start, before the database is opened, and after a failed swap. It may
/// itself be interrupted and called again. Returns what was undone, or null
/// when there was nothing to undo.
SwapKind? recoverData(Directory root, {SwapStep onStep = _noStep}) {
  final journal = _journal(root);
  SwapKind? undone;
  if (journal.existsSync()) {
    final (:kind, :existing) = _readJournal(journal);
    final (source, aside) = switch (kind) {
      SwapKind.restore => (stagingFolder(root), _before(root)),
      SwapKind.undo => (_before(root), _discarded(root)),
    };
    for (final item in dataItems) {
      final live = '${root.path}/$item';
      final kept = '${aside.path}/$item';
      final wasMoved = _exists(kept);
      // In place while the item of before is set aside, or never existed:
      // it is the incoming one, and goes back where it came from.
      if ((wasMoved || !existing.contains(item)) && _exists(live)) {
        _move(live, '${source.path}/$item', onStep);
      }
      if (wasMoved) _move(kept, live, onStep);
    }
    // Emptied: no longer a state of before.
    if (kind == SwapKind.restore) _delete(aside, onStep);
    onStep('end of recovery');
    journal.deleteSync();
    undone = kind;
  }
  _delete(stagingFolder(root), onStep);
  _delete(_discarded(root), onStep);
  final before = _before(root);
  if (before.existsSync() &&
      !File('${before.path}/$databaseEntry').existsSync()) {
    _delete(before, onStep);
  }
  return undone;
}

/// Moves the live items to [aside], then those of [source] in their place.
/// Deleting the witness is the moment the new data become the data.
void _swap(
  Directory root, {
  required SwapKind kind,
  required Directory source,
  required Directory aside,
  required SwapStep onStep,
}) {
  if (!File('${source.path}/$databaseEntry').existsSync()) {
    throw StateError('no database to put in place');
  }
  final existing = [
    for (final item in dataItems)
      if (_exists('${root.path}/$item')) item,
  ];
  final journal = _journal(root);
  final partial = File('${journal.path}.partial');
  onStep('witness');
  partial.writeAsStringSync(
    jsonEncode({'kind': kind.name, 'existing': existing}),
    flush: true,
  );
  partial.renameSync(journal.path);
  for (final item in existing) {
    _move('${root.path}/$item', '${aside.path}/$item', onStep);
  }
  for (final item in dataItems) {
    final incoming = '${source.path}/$item';
    if (_exists(incoming)) _move(incoming, '${root.path}/$item', onStep);
  }
  onStep('commit');
  journal.deleteSync();
}

({SwapKind kind, Set<String> existing}) _readJournal(File journal) {
  final json = jsonDecode(journal.readAsStringSync()) as Map;
  return (
    kind: SwapKind.values.byName(json['kind'] as String),
    existing: {...(json['existing'] as List).cast<String>()},
  );
}

bool _exists(String path) =>
    FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;

void _move(String from, String to, SwapStep onStep) {
  onStep('$from -> $to');
  if (FileSystemEntity.isDirectorySync(from)) {
    Directory(from).renameSync(to);
  } else {
    File(from).renameSync(to);
  }
}

void _throwAway(Directory root, Directory folder, SwapStep onStep) {
  if (!folder.existsSync()) return;
  final discarded = _discarded(root);
  _delete(discarded, onStep);
  _move(folder.path, discarded.path, onStep);
  _delete(discarded, onStep);
}

void _delete(Directory folder, SwapStep onStep) {
  if (!folder.existsSync()) return;
  onStep('delete ${folder.path}');
  folder.deleteSync(recursive: true);
}
