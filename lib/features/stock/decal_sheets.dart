/// Aftermarket decal sheets (brick 10d-2, docs/specs_decalques.md §3.1, §4):
/// kept in the stock (category « Décalques »), each used by one kit at
/// most. A sheet leaving a kit takes away its decals laid there and the
/// pages of its marking notice, after Eric's confirmation. Bought by hand:
/// « À acheter » puts it on the shopping list, « Reçu » takes it off.
library;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/utils/text_search.dart';
import '../manual/manual_repository.dart';

/// An aftermarket sheet as the stock shows it.
class SheetEntry {
  const SheetEntry({
    required this.sheet,
    this.kit,
    this.placed = 0,
    this.noticePages = const [],
    this.mark,
  });

  final DecalSheet sheet;

  /// The kit using it; null when in stock.
  final Kit? kit;

  /// Decals of the sheet laid on the kit's manual; a marker of the final
  /// marking linked to a step is the same decal, not counted again.
  final int placed;

  /// Pages of its marking notice in the kit's manual, in page order.
  final List<ManualPage> noticePages;

  /// On the shopping list (to buy, or ordered); null otherwise.
  final PurchaseMark? mark;

  bool get toBuy => mark != null && mark!.orderedAt == null;
  bool get ordered => mark?.orderedAt != null;
  bool get assigned => kit != null;

  String get title => sheetTitle(sheet);
}

/// « Cartograf 48-112 », or « Planche du commerce » when nameless; « Planche
/// de la boîte » for a kit's own sheet.
String sheetTitle(DecalSheet sheet) {
  if (sheet.origin == DecalSheetOrigin.kit) return 'Planche de la boîte';
  final name = [
    sheet.brand,
    sheet.reference,
  ].where((s) => s.trim().isNotEmpty).join(' ');
  return name.isEmpty ? 'Planche du commerce' : name;
}

/// « 1/48 · Spitfire Mk.I, No. 19 Sqn ».
String sheetDetails(DecalSheet sheet) =>
    [sheet.scale, sheet.subject].where((s) => s.trim().isNotEmpty).join(' · ');

/// « neuve », « entamée », « épuisée ».
String sheetStateText(DecalSheetState? state) => switch (state) {
  DecalSheetState.started => 'entamée',
  DecalSheetState.usedUp => 'épuisée',
  _ => 'neuve',
};

/// What Eric types for a sheet.
typedef SheetFields = ({
  String brand,
  String reference,
  String scale,
  String subject,
});

/// What a sheet leaving its kit takes away, to say so before.
typedef SheetLeaving = ({int placed, int pages});

class DecalSheetRepository {
  const DecalSheetRepository(this._db);

  final AppDatabase _db;

  /// Every aftermarket sheet, by brand and reference, kept up to date
  /// (drift watches the tables read).
  Stream<List<SheetEntry>> watchAftermarket() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.decalSheets,
          _db.decals,
          _db.decalPlacements,
          _db.manualPages,
          _db.purchaseMarks,
          _db.kits,
        },
      )
      .watch()
      .asyncMap((_) => _aftermarket());

  Future<List<SheetEntry>> _aftermarket() async {
    final sheets = await (_db.select(
      _db.decalSheets,
    )..where((s) => s.origin.equalsValue(DecalSheetOrigin.aftermarket))).get();
    final kits = {for (final k in await _db.select(_db.kits).get()) k.id: k};
    final placed = <int, int>{};
    for (final row in await (_db.select(_db.decalPlacements).join([
      innerJoin(
        _db.decals,
        _db.decals.id.equalsExp(_db.decalPlacements.decalId),
      ),
    ])..where(_db.decalPlacements.linkedPlacementId.isNull())).get()) {
      final sheetId = row.readTable(_db.decals).sheetId;
      placed[sheetId] = (placed[sheetId] ?? 0) + 1;
    }
    final pages = <int, List<ManualPage>>{};
    for (final page
        in await (_db.select(_db.manualPages)
              ..where((p) => p.decalSheetId.isNotNull())
              ..orderBy([(p) => OrderingTerm.asc(p.pageNumber)]))
            .get()) {
      pages.putIfAbsent(page.decalSheetId!, () => []).add(page);
    }
    final marks = {
      for (final m in await (_db.select(
        _db.purchaseMarks,
      )..where((m) => m.decalSheetId.isNotNull())).get())
        m.decalSheetId!: m,
    };
    return [
      for (final s in sheets)
        SheetEntry(
          sheet: s,
          kit: kits[s.kitId],
          placed: placed[s.id] ?? 0,
          noticePages: pages[s.id] ?? const [],
          mark: marks[s.id],
        ),
    ]..sort((a, b) => naturalCompare(searchKey(a.title), searchKey(b.title)));
  }

  /// A new aftermarket sheet, in stock (or [toBuy]) or on [kitId].
  Future<int> addSheet(
    SheetFields fields, {
    DecalSheetState state = DecalSheetState.fresh,
    int? kitId,
    bool toBuy = false,
  }) {
    return _db.transaction(() async {
      final id = await _db
          .into(_db.decalSheets)
          .insert(
            DecalSheetsCompanion.insert(
              origin: DecalSheetOrigin.aftermarket,
              brand: Value(fields.brand.trim()),
              reference: Value(fields.reference.trim()),
              scale: Value(fields.scale.trim()),
              subject: Value(fields.subject.trim()),
              stockState: Value(state),
              kitId: Value(kitId),
            ),
          );
      if (toBuy) await setToBuy(id, true);
      return id;
    });
  }

  Future<void> updateSheet(int sheetId, SheetFields fields) =>
      (_db.update(_db.decalSheets)..where((s) => s.id.equals(sheetId))).write(
        DecalSheetsCompanion(
          brand: Value(fields.brand.trim()),
          reference: Value(fields.reference.trim()),
          scale: Value(fields.scale.trim()),
          subject: Value(fields.subject.trim()),
        ),
      );

  Future<void> setState(int sheetId, DecalSheetState state) =>
      (_db.update(_db.decalSheets)..where((s) => s.id.equals(sheetId))).write(
        DecalSheetsCompanion(stockState: Value(state)),
      );

  /// « À acheter »: on the shopping list as a free article, or off it.
  Future<void> setToBuy(int sheetId, bool toBuy) async {
    await (_db.delete(
      _db.purchaseMarks,
    )..where((m) => m.decalSheetId.equals(sheetId))).go();
    if (!toBuy) return;
    await _db
        .into(_db.purchaseMarks)
        .insert(
          PurchaseMarksCompanion.insert(
            decalSheetId: Value(sheetId),
            addedByHand: const Value(true),
          ),
        );
  }

  Future<DecalSheet?> _sheet(int id) => (_db.select(
    _db.decalSheets,
  )..where((s) => s.id.equals(id))).getSingleOrNull();

  /// What [sheetId] would take away from its kit if it left it; linked
  /// markers go too, but count for no decal more.
  Future<SheetLeaving> leaving(int sheetId) async {
    final placed =
        await (_db.select(_db.decalPlacements).join([
              innerJoin(
                _db.decals,
                _db.decals.id.equalsExp(_db.decalPlacements.decalId),
              ),
            ])..where(
              _db.decals.sheetId.equals(sheetId) &
                  _db.decalPlacements.linkedPlacementId.isNull(),
            ))
            .get();
    final pages = await (_db.select(
      _db.manualPages,
    )..where((p) => p.decalSheetId.equals(sheetId))).get();
    return (placed: placed.length, pages: pages.length);
  }

  /// Puts [sheetId] on [kitId] (null: back in stock). Leaving a kit, its
  /// decals laid there and its notice pages go. Returns the image files of
  /// those pages, for the caller to delete.
  Future<List<String>> assign(int sheetId, int? kitId) {
    return _db.transaction(() async {
      final sheet = await _sheet(sheetId);
      if (sheet == null || sheet.kitId == kitId) return const [];
      final files = await _leaveKit(sheet);
      await (_db.update(
        _db.decalSheets,
      )..where((s) => s.id.equals(sheetId))).write(
        DecalSheetsCompanion(kitId: Value(kitId), variantId: const Value(null)),
      );
      return files;
    });
  }

  /// Deletes an aftermarket sheet, with what it had on its kit. Returns the
  /// image files of its notice pages.
  Future<List<String>> deleteSheet(int sheetId) {
    return _db.transaction(() async {
      final sheet = await _sheet(sheetId);
      if (sheet == null) return const [];
      final files = await _leaveKit(sheet);
      await (_db.delete(
        _db.decalSheets,
      )..where((s) => s.id.equals(sheetId))).go();
      return files;
    });
  }

  Future<List<String>> _leaveKit(DecalSheet sheet) async {
    if (sheet.kitId == null) return const [];
    final decalIds = [
      for (final d in await (_db.select(
        _db.decals,
      )..where((d) => d.sheetId.equals(sheet.id))).get())
        d.id,
    ];
    // A decal of another sheet replaced by one of these is damaged again,
    // its fate to choose anew.
    await (_db.update(
      _db.decalPlacements,
    )..where((p) => p.replacedById.isIn(decalIds))).write(
      const DecalPlacementsCompanion(
        damageOutcome: Value(null),
        replacedById: Value(null),
      ),
    );
    // Its decals go, and their placements with them (cascade).
    await (_db.delete(_db.decals)..where((d) => d.id.isIn(decalIds))).go();
    final pages =
        await (_db.select(_db.manualPages)
              ..where((p) => p.decalSheetId.equals(sheet.id))
              ..orderBy([(p) => OrderingTerm.desc(p.pageNumber)]))
            .get();
    final manual = ManualRepository(_db);
    for (final page in pages) {
      await manual.deletePage(page);
    }
    return [for (final p in pages) p.imagePath];
  }

  /// Marks [pageIds] (just imported into its kit's manual) as the marking
  /// notice of [sheetId].
  Future<void> setNoticePages(int sheetId, List<int> pageIds) =>
      (_db.update(_db.manualPages)..where((p) => p.id.isIn(pageIds))).write(
        ManualPagesCompanion(decalSheetId: Value(sheetId)),
      );

  /// A kit about to be deleted: its aftermarket sheets go back to the stock
  /// (their decals laid there go with the kit).
  Future<void> releaseSheetsOf(int kitId) async {
    final sheets =
        await (_db.select(_db.decalSheets)..where(
              (s) =>
                  s.kitId.equals(kitId) &
                  s.origin.equalsValue(DecalSheetOrigin.aftermarket),
            ))
            .get();
    for (final sheet in sheets) {
      await (_db.delete(
        _db.decals,
      )..where((d) => d.sheetId.equals(sheet.id))).go();
      await (_db.update(
        _db.decalSheets,
      )..where((s) => s.id.equals(sheet.id))).write(
        const DecalSheetsCompanion(kitId: Value(null), variantId: Value(null)),
      );
    }
  }
}

final decalSheetRepositoryProvider = Provider<DecalSheetRepository>(
  (ref) => DecalSheetRepository(ref.watch(databaseProvider)),
);

final aftermarketSheetsProvider = StreamProvider<List<SheetEntry>>(
  (ref) => ref.watch(decalSheetRepositoryProvider).watchAftermarket(),
);
