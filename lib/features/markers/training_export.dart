/// Export of the checked pages for training the marker detector on the PC
/// (brick 7e-2, spec 7.1): a .zip in the Ultralytics YOLO layout, shared
/// through the Android share menu.
///
/// ```text
/// data.yaml            class names, in MarkerKind order
/// pages.csv            which kit and page each image comes from
/// images/<name>.jpg    the page as stored by the app
/// labels/<name>.txt    one line per box: class cx cy w h (page fractions)
/// ```
///
/// Only the ready pages go in (see [PageTraining.ready]): covered by the
/// guided entry, a colour table alone and checked, or checked by hand on
/// the former markers screen. A proposed box never does. The export is
/// launched from the Apprentissage screen (`training_screen.dart`).
library;

import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import 'training_boxes.dart';

/// YOLO class names, index = [MarkerKind.index] (names of spec 7.1).
const yoloClassNames = [
  'step_number',
  'step_frame',
  'part_label',
  'colour_marker',
  'flag_tip',
  'decal_marker',
  'subassembly',
  'step_ref',
];

/// The label file of a page: one line `class cx cy w h` per box, clipped
/// to the page; empty boxes are left out.
String yoloLabels(Iterable<TrainingBox> boxes) {
  String f(double v) => v.toStringAsFixed(6);
  final lines = <String>[];
  for (final (:kind, :rect, source: _) in boxes) {
    final left = rect.left.clamp(0.0, 1.0);
    final top = rect.top.clamp(0.0, 1.0);
    final right = (rect.left + rect.width).clamp(0.0, 1.0);
    final bottom = (rect.top + rect.height).clamp(0.0, 1.0);
    if (right - left <= 0 || bottom - top <= 0) continue;
    lines.add(
      '${kind.index} ${f((left + right) / 2)} ${f((top + bottom) / 2)} '
      '${f(right - left)} ${f(bottom - top)}',
    );
  }
  return lines.isEmpty ? '' : '${lines.join('\n')}\n';
}

/// The dataset description read by Ultralytics. All images are listed as
/// training data: the split by kit is made on the PC, with `pages.csv`.
String yoloDataYaml() {
  final names = [
    for (var i = 0; i < yoloClassNames.length; i++)
      '  $i: ${yoloClassNames[i]}',
  ];
  return '# ScaleShade: checked manual pages (marker detector, spec 7.1)\n'
      'path: .\n'
      'train: images\n'
      'val: images\n'
      'names:\n'
      '${names.join('\n')}\n';
}

/// The file name (without extension) of a page in the export:
/// `k1_24004_p03`, from the kit id, its reference and the page number.
String exportPageName(Kit kit, ManualPage page) {
  final reference = kit.reference
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final number = page.pageNumber.toString().padLeft(2, '0');
  return [
    'k${kit.id}',
    if (reference.isNotEmpty) reference,
    'p$number',
  ].join('_');
}

String _csvCell(String value) => RegExp(r'[",;\n]').hasMatch(value)
    ? '"${value.replaceAll('"', '""')}"'
    : value;

/// What an export holds.
typedef TrainingExportSummary = ({File file, int pages, int boxes, int kits});

/// The ready pages of every kit, in kit and page order, with their kit and
/// training boxes.
Future<List<(Kit, ManualPage, PageTraining)>> readyPages(AppDatabase db) async {
  final kits = await (db.select(
    db.kits,
  )..orderBy([(k) => OrderingTerm.asc(k.id)])).get();
  final ready = <(Kit, ManualPage, PageTraining)>[];
  for (final kit in kits) {
    final training = await kitTraining(db, kit.id);
    final pages =
        await (db.select(db.manualPages)
              ..where((p) => p.kitId.equals(kit.id))
              ..orderBy([(p) => OrderingTerm.asc(p.pageNumber)]))
            .get();
    for (final page in pages) {
      final t = training[page.id];
      if (t != null && t.ready) ready.add((kit, page, t));
    }
  }
  return ready;
}

/// Writes the .zip of the ready pages of every kit into [folder]. Returns
/// null when no page is ready. A page whose image file is missing is left
/// out.
Future<TrainingExportSummary?> exportTrainingData({
  required AppDatabase db,
  required PhotoStore store,
  required Directory folder,
  DateTime? now,
}) async {
  final images = <(String, String)>[];
  final texts = <(String, String)>[];
  final csv = [
    'file;kit;manufacturer;reference;page;checked;verified_at;boxes',
  ];
  final kits = <int>{};
  var boxes = 0;
  for (final (kit, page, training) in await readyPages(db)) {
    final image = store.fileOf(page.imagePath);
    if (!image.existsSync()) continue;
    final labels = yoloLabels(training.boxes);
    final count = labels.isEmpty ? 0 : '\n'.allMatches(labels).length;
    final name = exportPageName(kit, page);
    images.add((image.path, 'images/$name.jpg'));
    texts.add(('labels/$name.txt', labels));
    csv.add(
      [
        '$name.jpg',
        kit.name,
        kit.manufacturer,
        kit.reference,
        '${page.pageNumber}',
        training.checkedByHand ? 'markers' : 'entry',
        page.verifiedAt?.toIso8601String() ?? '',
        '$count',
      ].map(_csvCell).join(';'),
    );
    kits.add(kit.id);
    boxes += count;
  }
  if (images.isEmpty) return null;
  texts
    ..add(('data.yaml', yoloDataYaml()))
    ..add(('pages.csv', '${csv.join('\n')}\n'));

  final date = (now ?? DateTime.now()).toIso8601String().substring(0, 10);
  final file = File('${folder.path}/scaleshade_reperes_$date.zip');
  final path = file.path;
  // Writing the images can take a few seconds: out of the screen's way.
  await Isolate.run(() async {
    final zip = ZipFileEncoder()..create(path, level: ZipFileEncoder.store);
    for (final (source, name) in images) {
      await zip.addFile(File(source), name);
    }
    for (final (name, content) in texts) {
      zip.addArchiveFile(ArchiveFile.string(name, content));
    }
    await zip.close();
  });
  return (file: file, pages: images.length, boxes: boxes, kits: kits.length);
}
