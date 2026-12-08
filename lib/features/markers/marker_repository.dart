/// The markers of the manual pages, boxed one by one for training the
/// marker detector (brick 7e, spec 7.1). The reading proposes boxes; Eric
/// checks, moves, draws or removes them, then marks the page "entièrement
/// vérifiée". Only checked pages are exported, never a proposed box.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../steps/step_repository.dart' show ZoneRect;
import 'training_boxes.dart';

/// Thrown when a page with proposed boxes left is marked as checked.
class ProposedMarkersLeft implements Exception {
  const ProposedMarkersLeft(this.count);

  final int count;
}

/// How a marker kind is called on screen.
String markerKindLabel(MarkerKind kind) => switch (kind) {
  MarkerKind.stepNumber => 'Numéro d’étape',
  MarkerKind.stepFrame => 'Cadre d’étape',
  MarkerKind.partLabel => 'Repère de pièce',
  MarkerKind.colourMarker => 'Case couleur',
  MarkerKind.flagTip => 'Pointe de drapeau',
  MarkerKind.decalMarker => 'Décalcomanie',
  MarkerKind.subassembly => 'Sous-ensemble',
};

/// The boxes the reading of a page proposes, from what it kept
/// ([readingJson], see `savePageReading`): step numbers, step frames when
/// the steps were read as frames (Revell), colour codes and part
/// references read next to the parts.
List<({MarkerKind kind, ZoneRect rect})> proposedMarkers(String readingJson) {
  final json = jsonDecode(readingJson) as Map<String, dynamic>;
  ZoneRect rect(List<dynamic> b) => (
    left: (b[0] as num).toDouble(),
    top: (b[1] as num).toDouble(),
    width: (b[2] as num).toDouble(),
    height: (b[3] as num).toDouble(),
  );
  return [
    for (final m in json['stepMarks'] as List? ?? const [])
      (
        kind: MarkerKind.stepNumber,
        rect: rect((m as Map<String, dynamic>)['box'] as List),
      ),
    // On a Platz page, the frames read are any thin rectangles: only the
    // Revell reading takes them for step frames.
    if (json['profile'] == 'Revell')
      for (final f in json['frames'] as List? ?? const [])
        (kind: MarkerKind.stepFrame, rect: rect(f as List)),
    for (final m in json['codeMarks'] as List? ?? const [])
      (
        kind: MarkerKind.colourMarker,
        rect: rect((m as Map<String, dynamic>)['box'] as List),
      ),
    for (final l in json['partLabels'] as List? ?? const [])
      (kind: MarkerKind.partLabel, rect: rect(l as List)),
  ];
}

class MarkerRepository {
  const MarkerRepository(this._db);

  final AppDatabase _db;

  Stream<List<PageMarker>> watchMarkers(int pageId) =>
      (_db.select(_db.pageMarkers)
            ..where((m) => m.pageId.equals(pageId))
            ..orderBy([(m) => OrderingTerm.asc(m.id)]))
          .watch();

  /// The markers of every page of a kit, by page id (counts per page).
  Stream<Map<int, List<PageMarker>>> watchKitMarkers(int kitId) {
    final query = _db.select(_db.pageMarkers).join([
      innerJoin(
        _db.manualPages,
        _db.manualPages.id.equalsExp(_db.pageMarkers.pageId),
      ),
    ])..where(_db.manualPages.kitId.equals(kitId));
    return query.watch().map((rows) {
      final byPage = <int, List<PageMarker>>{};
      for (final row in rows) {
        final m = row.readTable(_db.pageMarkers);
        byPage.putIfAbsent(m.pageId, () => []).add(m);
      }
      return byPage;
    });
  }

  /// Proposes the boxes the reading found on a page that has none yet and
  /// is not checked, except those the guided entry already boxes. Returns
  /// how many were proposed.
  Future<int> propose(int pageId) {
    return _db.transaction(() async {
      final page = await (_db.select(
        _db.manualPages,
      )..where((p) => p.id.equals(pageId))).getSingle();
      if (page.verifiedAt != null) return 0;
      final existing = await (_db.select(
        _db.pageMarkers,
      )..where((m) => m.pageId.equals(pageId))).get();
      if (existing.isNotEmpty) return 0;
      final reading = await (_db.select(
        _db.pageReadings,
      )..where((r) => r.pageId.equals(pageId))).getSingleOrNull();
      if (reading == null) return 0;
      final entered =
          (await kitTraining(_db, page.kitId))[pageId]?.boxes ?? const [];
      final proposed = [
        for (final p in proposedMarkers(reading.resultJson))
          if (!entered.any(
            (e) => e.kind == p.kind && overlapRatio(e.rect, p.rect) > 0.5,
          ))
            p,
      ];
      for (final p in proposed) {
        await _db
            .into(_db.pageMarkers)
            .insert(
              PageMarkersCompanion.insert(
                pageId: pageId,
                kind: p.kind,
                left: p.rect.left,
                top: p.rect.top,
                width: p.rect.width,
                height: p.rect.height,
                isProposed: const Value(true),
              ),
            );
      }
      return proposed.length;
    });
  }

  /// A box drawn by Eric.
  Future<int> add(int pageId, MarkerKind kind, ZoneRect rect) {
    return _db
        .into(_db.pageMarkers)
        .insert(
          PageMarkersCompanion.insert(
            pageId: pageId,
            kind: kind,
            left: rect.left,
            top: rect.top,
            width: rect.width,
            height: rect.height,
          ),
        );
  }

  /// Moves or resizes a box; a proposed one becomes Eric's.
  Future<void> move(int markerId, ZoneRect rect) {
    return (_db.update(
      _db.pageMarkers,
    )..where((m) => m.id.equals(markerId))).write(
      PageMarkersCompanion(
        left: Value(rect.left),
        top: Value(rect.top),
        width: Value(rect.width),
        height: Value(rect.height),
        isProposed: const Value(false),
      ),
    );
  }

  /// Changes what a box marks; a proposed one becomes Eric's.
  Future<void> setKind(int markerId, MarkerKind kind) {
    return (_db.update(
      _db.pageMarkers,
    )..where((m) => m.id.equals(markerId))).write(
      PageMarkersCompanion(kind: Value(kind), isProposed: const Value(false)),
    );
  }

  /// Eric checked these proposed boxes.
  Future<void> validate(Iterable<int> markerIds) {
    return (_db.update(_db.pageMarkers)
          ..where((m) => m.id.isIn(markerIds.toList())))
        .write(const PageMarkersCompanion(isProposed: Value(false)));
  }

  Future<void> delete(int markerId) =>
      (_db.delete(_db.pageMarkers)..where((m) => m.id.equals(markerId))).go();

  /// Puts back a box just removed (undo).
  Future<void> restore(PageMarker marker) =>
      _db.into(_db.pageMarkers).insert(marker.toCompanion(true));

  /// Marks the page as entirely checked: every marker on it is boxed. Throws
  /// [ProposedMarkersLeft] while proposed boxes are left. [verified] false
  /// takes the mark back.
  Future<void> setVerified(int pageId, bool verified) {
    return _db.transaction(() async {
      if (verified) {
        final left = await (_db.select(
          _db.pageMarkers,
        )..where((m) => m.pageId.equals(pageId) & m.isProposed)).get();
        if (left.isNotEmpty) throw ProposedMarkersLeft(left.length);
      }
      await (_db.update(
        _db.manualPages,
      )..where((p) => p.id.equals(pageId))).write(
        ManualPagesCompanion(
          verifiedAt: Value(verified ? DateTime.now() : null),
        ),
      );
    });
  }
}

final markerRepositoryProvider = Provider<MarkerRepository>(
  (ref) => MarkerRepository(ref.watch(databaseProvider)),
);

final pageMarkersProvider = StreamProvider.family<List<PageMarker>, int>(
  (ref, pageId) => ref.watch(markerRepositoryProvider).watchMarkers(pageId),
);

final kitMarkersProvider =
    StreamProvider.family<Map<int, List<PageMarker>>, int>(
      (ref, kitId) =>
          ref.watch(markerRepositoryProvider).watchKitMarkers(kitId),
    );
