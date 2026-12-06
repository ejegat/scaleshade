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
/// Only the pages Eric marked as entirely checked go in, and only the boxes
/// he checked: a proposed box never does.
library;

import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';

/// YOLO class names, index = [MarkerKind.index] (names of spec 7.1).
const yoloClassNames = [
  'step_number',
  'step_frame',
  'part_label',
  'colour_marker',
  'flag_tip',
  'decal_marker',
  'subassembly',
];

/// The label file of a page: one line `class cx cy w h` per checked box,
/// clipped to the page; proposed and empty boxes are left out.
String yoloLabels(Iterable<PageMarker> markers) {
  String f(double v) => v.toStringAsFixed(6);
  final lines = <String>[];
  for (final m in markers) {
    if (m.isProposed) continue;
    final left = m.left.clamp(0.0, 1.0);
    final top = m.top.clamp(0.0, 1.0);
    final right = (m.left + m.width).clamp(0.0, 1.0);
    final bottom = (m.top + m.height).clamp(0.0, 1.0);
    if (right - left <= 0 || bottom - top <= 0) continue;
    lines.add(
      '${m.kind.index} ${f((left + right) / 2)} ${f((top + bottom) / 2)} '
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

/// How many pages are checked, in all kits.
Future<int> countVerifiedPages(AppDatabase db) async {
  final count = db.manualPages.id.count();
  final row =
      await (db.selectOnly(db.manualPages)
            ..addColumns([count])
            ..where(db.manualPages.verifiedAt.isNotNull()))
          .getSingle();
  return row.read(count) ?? 0;
}

/// Writes the .zip of the checked pages of every kit into [folder]. Returns
/// null when no page is checked. A page whose image file is missing is
/// left out.
Future<TrainingExportSummary?> exportTrainingData({
  required AppDatabase db,
  required PhotoStore store,
  required Directory folder,
  DateTime? now,
}) async {
  final rows =
      await (db.select(db.manualPages).join([
              innerJoin(db.kits, db.kits.id.equalsExp(db.manualPages.kitId)),
            ])
            ..where(db.manualPages.verifiedAt.isNotNull())
            ..orderBy([
              OrderingTerm.asc(db.manualPages.kitId),
              OrderingTerm.asc(db.manualPages.pageNumber),
            ]))
          .get();
  final images = <(String, String)>[];
  final texts = <(String, String)>[];
  final csv = ['file;kit;manufacturer;reference;page;verified_at;boxes'];
  final kits = <int>{};
  var boxes = 0;
  for (final row in rows) {
    final page = row.readTable(db.manualPages);
    final kit = row.readTable(db.kits);
    final image = store.fileOf(page.imagePath);
    if (!image.existsSync()) continue;
    final markers = await (db.select(
      db.pageMarkers,
    )..where((m) => m.pageId.equals(page.id))).get();
    final labels = yoloLabels(markers);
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
        page.verifiedAt!.toIso8601String(),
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
