import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../stock/stock_repository.dart';
import 'purchase_list.dart';

/// Purchase marks (brick 8.3): what the computed shopping list cannot know.
/// "Commandé" marks an article ordered, "Je ne trouve pas" → "Choisir"
/// orders another paint in its place, a free article is added by hand.
/// "Reçu" (screen « Commandé ») puts the pots in the stock, which removes
/// the mark.
class PurchaseRepository {
  PurchaseRepository(this._db);

  final AppDatabase _db;

  /// Every mark, oldest first.
  Stream<List<PurchaseMark>> watchMarks() => (_db.select(
    _db.purchaseMarks,
  )..orderBy([(m) => OrderingTerm.asc(m.id)])).watch();

  Future<List<PurchaseMark>> _marksOf(String key) async => [
    for (final m in await _db.select(_db.purchaseMarks).get())
      if (articleKey(m.paintId, m.label, sheetId: m.decalSheetId) == key) m,
  ];

  /// A free article: a paint or a consumable to buy for no kit. Null when
  /// the article already has a mark (on the list by hand, or ordered).
  Future<int?> addFree({int? paintId, String? label, String? note}) {
    final name = label?.trim();
    return _db.transaction(() async {
      if ((await _marksOf(articleKey(paintId, name))).isNotEmpty) return null;
      return _db
          .into(_db.purchaseMarks)
          .insert(
            PurchaseMarksCompanion.insert(
              paintId: Value(paintId),
              label: Value(paintId == null ? name : null),
              addedByHand: const Value(true),
              note: Value(_clean(note)),
            ),
          );
    });
  }

  /// "Commandé": the article moves to the « Commandé » screen. Returns the
  /// id of its mark.
  Future<int> order(PurchaseLine line) async {
    if (line.mark case final mark?) {
      await _write(mark.id, PurchaseMarksCompanion(orderedAt: Value(_now())));
      return mark.id;
    }
    return _db
        .into(_db.purchaseMarks)
        .insert(
          PurchaseMarksCompanion.insert(
            paintId: Value(line.paint?.paint.id),
            label: Value(line.label),
            decalSheetId: Value(line.sheet?.sheet.id),
            orderedAt: Value(_now()),
          ),
        );
  }

  /// "Je ne trouve pas" → "Choisir": [paintId] is ordered in place of the
  /// line's paint. Another mark already on [paintId] gives way.
  Future<void> orderInstead(PurchaseLine line, int paintId) {
    final wanted = line.paint?.paint.id;
    if (wanted == null || wanted == paintId) return Future.value();
    return _db.transaction(() async {
      for (final other in await _marksOf('p:$paintId')) {
        if (other.id != line.mark?.id) await remove(other.id);
      }
      if (line.mark case final mark?) {
        await _write(
          mark.id,
          PurchaseMarksCompanion(
            paintId: Value(paintId),
            // The first request stays the one remembered.
            insteadOfPaintId: Value(mark.insteadOfPaintId ?? wanted),
            orderedAt: Value(_now()),
          ),
        );
        return;
      }
      await _db
          .into(_db.purchaseMarks)
          .insert(
            PurchaseMarksCompanion.insert(
              paintId: Value(paintId),
              insteadOfPaintId: Value(wanted),
              orderedAt: Value(_now()),
            ),
          );
    });
  }

  /// "Annuler la commande": back to « À acheter » (the paint asked for, when
  /// another was ordered in its place). A mark that only said "ordered"
  /// goes; a free article stays on the list.
  Future<void> cancelOrder(PurchaseMark mark) {
    if (!mark.addedByHand) return remove(mark.id);
    return _write(
      mark.id,
      PurchaseMarksCompanion(
        paintId: Value(mark.insteadOfPaintId ?? mark.paintId),
        insteadOfPaintId: const Value(null),
        orderedAt: const Value(null),
      ),
    );
  }

  /// "Reçu": [pots] closed pots enter the stock (which removes the mark).
  /// An article ordered in place of another becomes the chosen paint of
  /// [switchSwatches], the colours that asked for the other one.
  Future<void> receive(
    PurchaseMark mark, {
    required int pots,
    List<int> switchSwatches = const [],
  }) {
    return _db.transaction(() async {
      final stock = StockRepository(_db);
      if (mark.paintId case final paintId?) {
        await stock.addPaintPots(paintId, closed: pots);
        if (switchSwatches.isNotEmpty) {
          await (_db.update(_db.paletteSwatches)
                ..where((s) => s.id.isIn(switchSwatches)))
              .write(PaletteSwatchesCompanion(paintId: Value(paintId)));
        }
      } else if (mark.label case final label?) {
        await stock.addConsumablePots(label, closed: pots);
      }
      // A decal sheet: in stock once its mark goes.
      await remove(mark.id);
    });
  }

  /// "Tout réceptionner" → "Mettre en stock": every line of [lines] with
  /// its number of closed pots, in one go (see [receive]).
  Future<void> receiveAll(List<(PurchaseLine, int)> lines) {
    return _db.transaction(() async {
      for (final (line, pots) in lines) {
        if (line.mark case final mark?) {
          await receive(
            mark,
            pots: pots,
            switchSwatches: line.swatchesToSwitch,
          );
        }
      }
    });
  }

  Future<void> setNote(int id, String? note) =>
      _write(id, PurchaseMarksCompanion(note: Value(_clean(note))));

  Future<void> remove(int id) =>
      (_db.delete(_db.purchaseMarks)..where((m) => m.id.equals(id))).go();

  /// Puts a mark back as it was (undo), whether it was removed or changed.
  Future<void> restore(PurchaseMark mark) =>
      _db.into(_db.purchaseMarks).insertOnConflictUpdate(mark);

  Future<void> _write(int id, PurchaseMarksCompanion values) => (_db.update(
    _db.purchaseMarks,
  )..where((m) => m.id.equals(id))).write(values);

  static DateTime _now() => DateTime.now();

  static String? _clean(String? note) {
    final text = note?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}

final purchaseRepositoryProvider = Provider<PurchaseRepository>(
  (ref) => PurchaseRepository(ref.watch(databaseProvider)),
);

final purchaseMarksProvider = StreamProvider<List<PurchaseMark>>(
  (ref) => ref.watch(purchaseRepositoryProvider).watchMarks(),
);
