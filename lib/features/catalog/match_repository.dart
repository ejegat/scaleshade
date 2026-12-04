import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';

/// French labels of a match's confidence and source.
extension MatchConfidenceLabel on MatchConfidence {
  String get label => switch (this) {
    MatchConfidence.exact => 'exacte',
    MatchConfidence.close => 'proche',
    MatchConfidence.approximate => 'approchante',
  };

  /// Sort order: the best match first.
  int get rank => index;
}

extension MatchSourceLabel on MatchSource {
  String get label => switch (this) {
    MatchSource.manufacturer => 'fabricant',
    MatchSource.community => 'communauté',
    MatchSource.personal => 'perso',
  };
}

/// One paint equivalent to another, seen from the first one.
class Equivalent {
  const Equivalent({
    required this.paintId,
    required this.confidence,
    required this.source,
    required this.matchId,
  });

  final int paintId;
  final MatchConfidence confidence;
  final MatchSource source;
  final int matchId;
}

/// All matches, looked up both ways: a match between A and B makes B an
/// equivalent of A and A an equivalent of B.
class MatchIndex {
  MatchIndex(Iterable<PaintMatch> matches) {
    for (final m in matches) {
      _add(m.paintAId, m.paintBId, m);
      _add(m.paintBId, m.paintAId, m);
    }
  }

  static final empty = MatchIndex(const []);

  final _byPaint = <int, List<Equivalent>>{};

  void _add(int from, int to, PaintMatch m) {
    _byPaint
        .putIfAbsent(from, () => [])
        .add(
          Equivalent(
            paintId: to,
            confidence: m.confidence,
            source: m.source,
            matchId: m.id,
          ),
        );
  }

  /// Equivalents of [paintId], one per paint, keeping the best confidence
  /// when several sources agree.
  List<Equivalent> of(int paintId) {
    final best = <int, Equivalent>{};
    for (final e in _byPaint[paintId] ?? const <Equivalent>[]) {
      final current = best[e.paintId];
      if (current == null || e.confidence.rank < current.confidence.rank) {
        best[e.paintId] = e;
      }
    }
    return best.values.toList()
      ..sort((a, b) => a.confidence.rank.compareTo(b.confidence.rank));
  }

  /// Best confidence between two paints, or null when they do not match.
  MatchConfidence? between(int a, int b) {
    for (final e in of(a)) {
      if (e.paintId == b) return e.confidence;
    }
    return null;
  }
}

/// Reads and writes paint matches. In this version only Eric's own matches
/// are recorded; manufacturer and community tables will be imported later.
class MatchRepository {
  const MatchRepository(this._db);

  final AppDatabase _db;

  Stream<MatchIndex> watchMatches() {
    return _db.select(_db.paintMatches).watch().map(MatchIndex.new);
  }

  /// Records that two paints match, according to Eric. Replaces his previous
  /// confidence for the same pair, whichever way it was recorded.
  Future<void> savePersonal(
    int paintA,
    int paintB,
    MatchConfidence confidence,
  ) {
    return _db.transaction(() async {
      await _deletePersonal(paintA, paintB);
      await _db
          .into(_db.paintMatches)
          .insert(
            PaintMatchesCompanion.insert(
              paintAId: paintA,
              paintBId: paintB,
              confidence: confidence,
              source: MatchSource.personal,
            ),
          );
    });
  }

  /// Forgets one of Eric's matches.
  Future<void> deletePersonal(int paintA, int paintB) {
    return _deletePersonal(paintA, paintB);
  }

  Future<void> _deletePersonal(int paintA, int paintB) {
    return (_db.delete(_db.paintMatches)..where(
          (m) =>
              m.source.equalsValue(MatchSource.personal) &
              ((m.paintAId.equals(paintA) & m.paintBId.equals(paintB)) |
                  (m.paintAId.equals(paintB) & m.paintBId.equals(paintA))),
        ))
        .go();
  }
}

final matchRepositoryProvider = Provider<MatchRepository>(
  (ref) => MatchRepository(ref.watch(databaseProvider)),
);

final matchesProvider = StreamProvider<MatchIndex>(
  (ref) => ref.watch(matchRepositoryProvider).watchMatches(),
);
