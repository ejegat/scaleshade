/// Tables of the V0 data model (see CLAUDE.md and docs/specs.md).
///
/// Three families: the paint catalogue (brands, paints, matches), what Eric
/// owns or wants to buy (stock, shopping list), and his kits (pages, steps,
/// parts, palette swatches, placements).
///
/// Positions on a manual page are stored as fractions of the page size
/// (0.0 to 1.0) so they stay valid whatever the image resolution.
library;

import 'package:drift/drift.dart';

import 'enums.dart';

// ---------------------------------------------------------------------------
// Paint catalogue
// ---------------------------------------------------------------------------

/// Paint manufacturer (Vallejo, Tamiya, Humbrol…).
class Brands extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

/// A paint reference that exists in a brand's colour chart, owned or not.
class Paints extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get brandId => integer().references(Brands, #id)();

  /// Product line, e.g. "Model Color" or "Acrylic Mini".
  TextColumn get range => text()();

  /// Reference printed on the pot, e.g. "XF-62" or "70.887".
  TextColumn get code => text()();
  TextColumn get name => text()();

  /// Preview colour as ARGB (0xFFRRGGBB).
  IntColumn get color => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {brandId, range, code},
  ];
}

/// Equivalence between two paints. Not directional: look it up both ways.
@DataClassName('PaintMatch')
class PaintMatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  @ReferenceName('matchesAsA')
  IntColumn get paintAId =>
      integer().references(Paints, #id, onDelete: KeyAction.cascade)();
  @ReferenceName('matchesAsB')
  IntColumn get paintBId =>
      integer().references(Paints, #id, onDelete: KeyAction.cascade)();
  TextColumn get confidence => textEnum<MatchConfidence>()();
  TextColumn get source => textEnum<MatchSource>()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {paintAId, paintBId, source},
  ];
}

// ---------------------------------------------------------------------------
// Stock and shopping
// ---------------------------------------------------------------------------

/// What Eric owns of one paint reference, or of a consumable (primer,
/// varnish, putty…) named by [label]: one entry per item, its pots counted
/// as closed and opened (total = both). At 0 pot the entry stays, "vide".
class StockItems extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The catalogue paint; null for a consumable.
  IntColumn get paintId =>
      integer().nullable().unique().references(Paints, #id)();

  /// Name of a consumable ("Apprêt gris Tamiya"); null for a paint.
  TextColumn get label => text().nullable()();

  /// Kind of a consumable (brick 10d): a decal need is met by any product
  /// of its kind in stock. Always [ConsumableKind.none] for a paint.
  TextColumn get consumableKind => textEnum<ConsumableKind>().withDefault(
    Constant(ConsumableKind.none.name),
  )();

  /// New pots, not opened yet.
  IntColumn get closedCount => integer().withDefault(const Constant(0))();

  /// Pots in use.
  IntColumn get openedCount => integer().withDefault(const Constant(0))();
}

/// What a kit needs besides its palette, added by Eric (brick 8.2): what
/// the manual does not give (primer, varnish, putty, a colour added). A
/// catalogue paint or a consumable named freely, with a note. The needs
/// taken from the palette are computed, never stored.
class KitExtraNeeds extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// The catalogue paint; null for a consumable.
  IntColumn get paintId => integer().nullable().references(Paints, #id)();

  /// Name of a consumable ("Apprêt gris Tamiya"), matched with the stock's
  /// consumables by name (case, accents ignored); null for a paint.
  TextColumn get label => text().nullable()();

  /// Why it is needed ("vernis final", "2 couches").
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// What the shopping list cannot work out from the needs and the stock
/// (brick 8.3): an article ordered, maybe instead of the paint asked for
/// ("Je ne trouve pas"), or a free article to buy for no kit. A paint
/// ([paintId]) or a consumable ([label]). Gone once the article is in stock.
class PurchaseMarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get paintId => integer().nullable().references(
    Paints,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// Name of a consumable, matched with the stock by name (case, accents
  /// ignored); null for a paint.
  TextColumn get label => text().nullable()();

  /// The paint asked for, when "Je ne trouve pas" ordered [paintId] in its
  /// place. At "Reçu", [paintId] becomes the chosen paint of its colours.
  IntColumn get insteadOfPaintId => integer().nullable().references(
    Paints,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// Put on the list by hand (a free article), not needed by a kit.
  BoolColumn get addedByHand => boolean().withDefault(const Constant(false))();

  /// When it was ordered; null while it is still to buy.
  DateTimeColumn get orderedAt => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// An aftermarket decal sheet bought by hand (brick 10d-2), with neither
  /// [paintId] nor [label]; at "Reçu" the sheet is in stock.
  IntColumn get decalSheetId => integer().nullable().references(
    DecalSheets,
    #id,
    onDelete: KeyAction.cascade,
  )();
}

// ---------------------------------------------------------------------------
// Kits
// ---------------------------------------------------------------------------

/// Kit manufacturer (Tamiya, Airfix, Revell…), offered in the kit form.
/// Not a paint brand. Kits store the name itself (Kits.manufacturer); a
/// rename updates them.
class KitBrands extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

/// A model kit box.
class Kits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// Kit manufacturer, a KitBrands name; empty when unknown.
  TextColumn get manufacturer => text()();

  /// Manufacturer's product number.
  TextColumn get reference => text()();

  /// Scale as printed on the box, e.g. "1/48".
  TextColumn get scale => text()();
  TextColumn get status =>
      textEnum<KitStatus>().withDefault(Constant(KitStatus.notStarted.name))();
  TextColumn get barcode => text().nullable()();

  /// Box photo, relative to the app's files folder (see PhotoStore); null
  /// when there is none.
  TextColumn get photoPath => text().nullable()();

  /// Decoration scheme Eric chose (A, B, C…); null while the palette has
  /// only colours common to all schemes.
  TextColumn get scheme => text().nullable()();

  /// How the parts are numbered: per sprue, or plain numbers (Revell).
  TextColumn get partNumbering => textEnum<PartNumbering>().withDefault(
    Constant(PartNumbering.bySprue.name),
  )();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// « Regrouper les décalques » (brick 10c): decal sessions of steps that
  /// follow each other are merged into one. Off by default.
  BoolColumn get groupDecalSessions =>
      boolean().withDefault(const Constant(false))();

  /// The variant Eric builds (brick 9), a [SchemeVariants] id; null = the
  /// manual's own scheme. No foreign key on purpose (the variants already
  /// refer to their kit): an unknown id reads as the original.
  IntColumn get activeVariantId => integer().nullable()();
}

/// An imported page of a kit's manual.
class ManualPages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// Display order, starting at 1.
  IntColumn get pageNumber => integer()();

  /// Image file, relative to the app's files folder (see PhotoStore).
  TextColumn get imagePath => text()();

  /// Image size in pixels, to keep annotations aligned with the page.
  IntColumn get imageWidth => integer().withDefault(const Constant(0))();
  IntColumn get imageHeight => integer().withDefault(const Constant(0))();

  /// Stylus annotation layer as JSON (see features/manual/annotations.dart),
  /// null when empty. The page image itself is never modified by it.
  TextColumn get annotations => text().nullable()();

  /// When Eric marked every marker of the page (PageMarkers): only such
  /// pages are exported to train the detector. Null: not checked.
  DateTimeColumn get verifiedAt => dateTime().nullable()();

  /// The aftermarket decal sheet whose marking notice this page is (brick
  /// 10d-2): it leaves the kit with the sheet. Null for the kit's manual.
  IntColumn get decalSheetId => integer().nullable().references(
    DecalSheets,
    #id,
    onDelete: KeyAction.setNull,
  )();

  @override
  List<Set<Column>> get uniqueKeys => [
    {kitId, pageNumber},
  ];
}

/// A marker of a manual page boxed for training the detector (brick 7e):
/// proposed from the reading, then checked, moved or drawn by Eric.
/// Position in fractions of the page.
class PageMarkers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<MarkerKind>()();
  RealColumn get left => real()();
  RealColumn get top => real()();
  RealColumn get width => real()();
  RealColumn get height => real()();

  /// Proposed by the reading, not checked yet: never exported.
  BoolColumn get isProposed => boolean().withDefault(const Constant(false))();
}

/// A step of the manual: an assembly step, numbered 1 to N, or the final
/// marking of a scheme (brick 10).
class BuildSteps extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// Assembly steps: 1 to N, always continuous. Marking steps: from
  /// [markingStepBase] up, never shown, out of the way of the renumbering.
  IntColumn get number => integer()();

  /// Assembly or final marking (brick 10). A marking step has one zone
  /// covering the whole of each of its pages.
  TextColumn get kind =>
      textEnum<StepKind>().withDefault(Constant(StepKind.assembly.name))();

  /// Scheme of a marking step (A, B…); null for all schemes, and for an
  /// assembly step.
  TextColumn get scheme => text().nullable()();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();

  /// The step starts a sub-assembly from loose parts instead of going on
  /// from the step before (ergonomics lot 7).
  BoolColumn get startsSubassembly =>
      boolean().withDefault(const Constant(false))();

  /// Eric's own assembly order (ergonomics lot 8), set on the first step of
  /// a sub-assembly only: the whole sub-assembly is built right after this
  /// step. Null keeps the manual's order. No foreign key, like
  /// [PlacementColours.paintAfterStepId]: a step gone, or no longer before
  /// the step taking the sub-assembly up, reads as the manual's order.
  IntColumn get mountAfterStepId => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {kitId, number},
  ];
}

/// A step reference printed on the manual (ergonomics lot 7): the step
/// [stepId] takes up the sub-assembly built at the earlier step
/// [fromStepId] (circled ③, arrow « from step 3 »). Entered by hand with the
/// « Étape » tool; nothing is guessed.
class StepLinks extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The step that takes the sub-assembly up.
  IntColumn get stepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();

  /// The earlier step taken up.
  IntColumn get fromStepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();

  /// Box of the printed reference, in fractions of the page.
  RealColumn get left => real()();
  RealColumn get top => real()();
  RealColumn get width => real()();
  RealColumn get height => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Rectangle covering a step on one page. A step spanning two pages has two
/// zones.
class StepZones extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get stepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();
  RealColumn get left => real()();
  RealColumn get top => real()();
  RealColumn get width => real()();
  RealColumn get height => real()();

  /// Proposed by the automatic reading (brick 7) and not checked by Eric
  /// yet. Any change by Eric makes it his own (false).
  BoolColumn get isProposed => boolean().withDefault(const Constant(false))();

  /// Eric checked the step on this page: every colour mark and part is
  /// placed (brick 7d). Set on all the zones of a step at once.
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();
}

/// What the automatic reading found on a page (brick 7): raw marks with
/// their positions as fractions of the page, as JSON. Kept so proposals can
/// be recomputed without reading the image again.
class PageReadings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get pageId => integer().unique().references(
    ManualPages,
    #id,
    onDelete: KeyAction.cascade,
  )();
  DateTimeColumn get readAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get resultJson => text()();
}

/// A row of the manual's colour table (brick 7b): the code printed, where
/// it is printed, and the palette swatch it became once Eric validated it.
/// Validated rows are the reference the reading uses next to the parts.
class ColourTableRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// Order in the table, from 1.
  IntColumn get position => integer()();

  /// Catalogue code of the colour, e.g. "C28"; empty when not read.
  TextColumn get code => text()();

  /// The mark printed next to the parts, e.g. "28" (Platz), "XF-16"
  /// (Tamiya) or "A" (a Revell letter); empty when not read. Null on rows
  /// stored before it existed: the code then stands for it.
  TextColumn get label => text().nullable()();

  /// Codes of other ranges on the same row, for information ("H18 · 4681").
  TextColumn get otherCodes => text().nullable()();

  /// Page and box of the code as printed, fractions of the page; null for a
  /// row Eric added by hand.
  IntColumn get pageId => integer().nullable().references(
    ManualPages,
    #id,
    onDelete: KeyAction.setNull,
  )();
  RealColumn get left => real().nullable()();
  RealColumn get top => real().nullable()();
  RealColumn get width => real().nullable()();
  RealColumn get height => real().nullable()();

  /// The palette colour of this row; null while it is not validated.
  IntColumn get swatchId => integer().nullable().references(
    PaletteSwatches,
    #id,
    onDelete: KeyAction.setNull,
  )();
}

/// A sprue of the kit's box, declared by Eric (brick 7c): its name, how
/// many parts it holds and how many copies the box has. Per-sprue
/// numbering creates its parts 1 to [partCount].
class Sprues extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// Letter printed on the sprue ("B", "PE": its parts are "B12"), or a
  /// name Eric gives when the manual prints none ("Carrosserie").
  TextColumn get name => text()();
  IntColumn get partCount => integer()();

  /// Identical sprues in the box.
  IntColumn get copies => integer().withDefault(const Constant(1))();

  /// Order of declaration.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {kitId, name},
  ];
}

/// A part of the kit, declared with its sprue (brick 7c) or added by hand.
class Parts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// Its sprue; null for a plain number with no sprue. Deleting a sprue
  /// deletes its parts.
  IntColumn get sprueId => integer().nullable().references(
    Sprues,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// Number on its sprue ("28" of "B28") or in the kit (Revell "26").
  IntColumn get number => integer()();

  /// Name shown, worked out from the sprue, the number and the kit's
  /// numbering ("B28", "28", "Carrosserie 3"); kept up to date by
  /// parts_upkeep.dart, unique in the kit.
  TextColumn get reference => text()();

  /// Not used in this version of the kit.
  BoolColumn get isUnused => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {kitId, reference},
  ];
}

/// A numbered colour of the kit's palette.
@DataClassName('PaletteSwatch')
class PaletteSwatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();
  IntColumn get number => integer()();

  /// Colour code as printed in the manual, e.g. "XF-62" or "H330".
  TextColumn get manualCode => text()();

  /// Decoration scheme (A, B, C…); null for a colour used by all schemes.
  TextColumn get scheme => text().nullable()();

  /// Catalogue paint the manual calls for; null when its code is not in the
  /// catalogue.
  @ReferenceName('swatchesAsManualPaint')
  IntColumn get manualPaintId => integer().nullable().references(Paints, #id)();

  /// Paint Eric chose himself (a variant or an equivalent); null to follow
  /// the automatic proposal, which tracks the stock (see palette_review.dart).
  @ReferenceName('swatchesAsChosenPaint')
  IntColumn get paintId => integer().nullable().references(Paints, #id)();

  /// Added by « + Nouvelle couleur » for a decal painted instead (brick
  /// 10c): it goes again when no longer used anywhere.
  BoolColumn get addedForDecal =>
      boolean().withDefault(const Constant(false))();
}

/// A part placed at a step (brick 7d): the printed reference of the part
/// on a page of the step. Its colours are in [PlacementColours]; a placement
/// with no colour is a part fitted unpainted.
class Placements extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Tied to the step and the page, not to the zone: a zone is recreated
  /// when the page is cropped again.
  IntColumn get stepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();
  IntColumn get partId =>
      integer().references(Parts, #id, onDelete: KeyAction.cascade)();

  /// Page where the part is drawn (a step may span two pages).
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();

  /// Point of the part's reference on the page.
  RealColumn get x => real()();
  RealColumn get y => real()();

  /// Box of the printed reference around the point, found in the page image
  /// (brick 7e), fractions of the page; null while not found (a placement
  /// from before 7e, whose point is on a colour mark, or nothing
  /// character-like at the point). Exported as a `partLabel`.
  RealColumn get labelLeft => real().nullable()();
  RealColumn get labelTop => real().nullable()();
  RealColumn get labelWidth => real().nullable()();
  RealColumn get labelHeight => real().nullable()();
}

/// One more printed reference of a placed part on its page (brick 7e): a
/// part drawn twice in a step ("A7" left and right) has one placement, with
/// its colours, and one more reference here for each other print, so that
/// each is boxed for the training export.
class PlacementLabels extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get placementId =>
      integer().references(Placements, #id, onDelete: KeyAction.cascade)();

  /// Point touched on the reference, fractions of the page.
  RealColumn get x => real()();
  RealColumn get y => real()();

  /// Box of the printed reference, as [Placements.labelLeft]; null while
  /// not found.
  RealColumn get labelLeft => real().nullable()();
  RealColumn get labelTop => real().nullable()();
  RealColumn get labelWidth => real().nullable()();
  RealColumn get labelHeight => real().nullable()();
}

/// A colour of a placed part at its step. Carries the "painted" state: a
/// part in two colours may have one painted and not the other.
class PlacementColours extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get placementId =>
      integer().references(Placements, #id, onDelete: KeyAction.cascade)();
  IntColumn get swatchId =>
      integer().references(PaletteSwatches, #id, onDelete: KeyAction.cascade)();
  BoolColumn get isPainted => boolean().withDefault(const Constant(false))();

  /// When to paint (ergonomics lot 6): null = before assembly, on the
  /// sprue; a step id = after that step is assembled (the placement's step
  /// or a later one). No foreign key on purpose: a step that is gone, or
  /// now before the placement's step, reads as the placement's step.
  IntColumn get paintAfterStepId => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {placementId, swatchId},
  ];
}

/// A colour marker printed on the manual (■28, a Revell flag) and boxed by
/// Eric at a step (brick 7d). It counts in the step's colours, with or
/// without a part near it.
class ColourMarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get stepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();
  IntColumn get swatchId =>
      integer().references(PaletteSwatches, #id, onDelete: KeyAction.cascade)();

  /// Box of the printed marker, in fractions of the page.
  RealColumn get left => real()();
  RealColumn get top => real()();
  RealColumn get width => real()();
  RealColumn get height => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// When to paint, as [PlacementColours.paintAfterStepId] (a sub-assembly
  /// painted once built).
  IntColumn get paintAfterStepId => integer().nullable()();

  /// Ticked painted (lot 17b), whatever the scheme shown. Only asked for a
  /// mark no part of its step explains: the others follow those parts.
  BoolColumn get isPainted => boolean().withDefault(const Constant(false))();
}

// ---------------------------------------------------------------------------
// Decals (brick 10, docs/specs_decalques.md)
// ---------------------------------------------------------------------------

/// A sheet of decals, for one kit at most: the kit's own sheet (made with
/// the kit), or an aftermarket sheet kept in the stock.
class DecalSheets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get origin => textEnum<DecalSheetOrigin>()();

  /// Maker, reference, scale and subject of an aftermarket sheet; empty for
  /// the kit's own sheet.
  TextColumn get brand => text().withDefault(const Constant(''))();
  TextColumn get reference => text().withDefault(const Constant(''))();
  TextColumn get scale => text().withDefault(const Constant(''))();
  TextColumn get subject => text().withDefault(const Constant(''))();

  /// Stock state of an aftermarket sheet; null for a kit's own sheet.
  TextColumn get stockState => textEnum<DecalSheetState>().nullable()();

  /// The kit using the sheet; null for an aftermarket sheet in stock. No
  /// assignment table: a sheet has one kit at most.
  IntColumn get kitId =>
      integer().nullable().references(Kits, #id, onDelete: KeyAction.cascade)();

  /// The variant of its kit an aftermarket sheet is kept for (brick 9); null
  /// when it serves whatever the scheme.
  IntColumn get variantId => integer().nullable().references(
    SchemeVariants,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get notes => text().nullable()();
}

/// A decal of a sheet, by its printed number (`14`, `14a`, free text). Born
/// at its first placement: decals are never declared beforehand.
class Decals extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sheetId =>
      integer().references(DecalSheets, #id, onDelete: KeyAction.cascade)();
  TextColumn get number => text()();
}

/// A decal laid at a step, or on the final marking, with the box of its
/// printed marker. Each placement counts for one decal.
class DecalPlacements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();
  IntColumn get stepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();
  IntColumn get decalId =>
      integer().references(Decals, #id, onDelete: KeyAction.cascade)();

  /// Scheme (A, B…); null for all schemes.
  TextColumn get scheme => text().nullable()();

  /// The variant this decal was laid for (brick 9); null = the original, so
  /// every variant of its scheme.
  IntColumn get variantId => integer().nullable().references(
    SchemeVariants,
    #id,
    onDelete: KeyAction.cascade,
  )();

  /// Box of the printed marker, in fractions of the page.
  RealColumn get left => real()();
  RealColumn get top => real()();
  RealColumn get width => real()();
  RealColumn get height => real()();
  TextColumn get state =>
      textEnum<DecalState>().withDefault(Constant(DecalState.todo.name))();

  /// What became of a damaged decal; null otherwise.
  TextColumn get damageOutcome => textEnum<DecalDamageOutcome>().nullable()();

  /// The decal laid instead of a damaged one (another sheet of the kit).
  IntColumn get replacedById => integer().nullable().references(
    Decals,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// A marker of the final marking linked to the placement made at a step:
  /// the same decal, never counted twice.
  IntColumn get linkedPlacementId => integer().nullable().references(
    DecalPlacements,
    #id,
    onDelete: KeyAction.cascade,
  )();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// A colour painted instead of a damaged decal (brick 10c): a paint need of
/// the kit, like the colours of the parts.
class DecalPlacementColours extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get placementId =>
      integer().references(DecalPlacements, #id, onDelete: KeyAction.cascade)();
  IntColumn get swatchId =>
      integer().references(PaletteSwatches, #id, onDelete: KeyAction.cascade)();

  /// A colour is painted once instead of a decal (lot 15).
  @override
  List<Set<Column>> get uniqueKeys => [
    {placementId, swatchId},
  ];
}

// ---------------------------------------------------------------------------
// Scheme variants (brick 9, docs/specs_variantes.md §5)
// ---------------------------------------------------------------------------

/// A paint scheme of Eric's own, next to the manual's: only what differs
/// from the original is stored. Four per kit at most (VariantRepository).
class SchemeVariants extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kitId =>
      integer().references(Kits, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();

  /// Scheme of the manual it starts from (A, B…); null when there is one.
  TextColumn get baseScheme => text().nullable()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// A colour of a variant's own: what the variant asks for, and the pot.
class VariantColours extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get variantId =>
      integer().references(SchemeVariants, #id, onDelete: KeyAction.cascade)();

  /// Paint asked for; null for a code outside the catalogue or a mix.
  @ReferenceName('variantColoursAsAsked')
  IntColumn get paintId => integer().nullable().references(Paints, #id)();

  /// Code as shown: the paint's, or the one typed.
  TextColumn get manualCode => text().nullable()();

  /// Pot Eric chose; null to follow the automatic proposal.
  @ReferenceName('variantColoursAsPot')
  IntColumn get potPaintId => integer().nullable().references(Paints, #id)();

  /// Original colour it comes from (5 gives 5a); null for one added by a
  /// touch-up (V1).
  IntColumn get fromSwatchId => integer().nullable().references(
    PaletteSwatches,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// "a", "b"… after the original's number, or the number after "V".
  TextColumn get suffix => text()();
  TextColumn get label => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// What an original colour becomes in a variant: no row = unchanged, one =
/// replaced everywhere, several = to share out part by part (brick 9b).
/// Exactly one of the two targets is set.
class VariantSwatchTargets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get variantId =>
      integer().references(SchemeVariants, #id, onDelete: KeyAction.cascade)();
  @ReferenceName('variantTargetsOf')
  IntColumn get swatchId =>
      integer().references(PaletteSwatches, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get targetColourId => integer().nullable().references(
    VariantColours,
    #id,
    onDelete: KeyAction.cascade,
  )();
  @ReferenceName('variantTargetsTo')
  IntColumn get targetSwatchId => integer().nullable().references(
    PaletteSwatches,
    #id,
    onDelete: KeyAction.cascade,
  )();
}

/// A placement whose colours a variant sets itself, whatever the original
/// and the matching say; no [VariantPlacementColours] = « Aucune ».
class VariantPlacements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get variantId =>
      integer().references(SchemeVariants, #id, onDelete: KeyAction.cascade)();
  IntColumn get placementId =>
      integer().references(Placements, #id, onDelete: KeyAction.cascade)();
  TextColumn get origin => textEnum<VariantPlacementOrigin>()();

  /// Colours of the original (swatch ids, "3,7") and number of colours set,
  /// when Eric last set them: the part is to check once either differs
  /// (brick 9b). Null: not known.
  TextColumn get originalColours => text().nullable()();
  IntColumn get colourCount => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {variantId, placementId},
  ];
}

/// One colour of a [VariantPlacements]: a colour of the variant or one of
/// the original, exactly one of the two.
class VariantPlacementColours extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get variantPlacementId => integer().references(
    VariantPlacements,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get colourId => integer().nullable().references(
    VariantColours,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get swatchId => integer().nullable().references(
    PaletteSwatches,
    #id,
    onDelete: KeyAction.cascade,
  )();
  BoolColumn get isPainted => boolean().withDefault(const Constant(false))();

  /// When to paint, as [PlacementColours.paintAfterStepId].
  IntColumn get paintAfterStepId => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// The colour of a mark without a part, when its colour has several targets
/// (brick 9b).
class VariantMarkTargets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get variantId =>
      integer().references(SchemeVariants, #id, onDelete: KeyAction.cascade)();
  IntColumn get markId =>
      integer().references(ColourMarks, #id, onDelete: KeyAction.cascade)();
  IntColumn get colourId => integer().nullable().references(
    VariantColours,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get swatchId => integer().nullable().references(
    PaletteSwatches,
    #id,
    onDelete: KeyAction.cascade,
  )();

  @override
  List<Set<Column>> get uniqueKeys => [
    {variantId, markId},
  ];
}

/// Eric's notes on a page for one variant (brick 9b), over those of the
/// original ([ManualPages.annotations], same JSON). No row = no note.
class VariantNotes extends Table {
  IntColumn get variantId =>
      integer().references(SchemeVariants, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageId =>
      integer().references(ManualPages, #id, onDelete: KeyAction.cascade)();
  TextColumn get annotations => text()();

  @override
  Set<Column> get primaryKey => {variantId, pageId};
}

/// « Garder la peinture avant » (ergonomics lot 17c): a suggestion to
/// assemble first refused, for a step and a scheme.
@DataClassName('KeptPaintBefore')
class KeptPaintsBefore extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The step, or the last one of the sub-assembly when [wholeSubassembly].
  IntColumn get stepId =>
      integer().references(BuildSteps, #id, onDelete: KeyAction.cascade)();
  BoolColumn get wholeSubassembly =>
      boolean().withDefault(const Constant(false))();

  /// The [SchemeVariants] id, or null for the original, then in [scheme]
  /// (A, B…; null when the manual has one). No foreign key on purpose: a
  /// variant deleted then brought back keeps its refusals.
  IntColumn get variantId => integer().nullable()();
  TextColumn get scheme => text().nullable()();
}

/// A decal of the original not laid in a variant (« Ne pas poser »).
class DecalPlacementHidden extends Table {
  IntColumn get placementId =>
      integer().references(DecalPlacements, #id, onDelete: KeyAction.cascade)();
  IntColumn get variantId =>
      integer().references(SchemeVariants, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {placementId, variantId};
}
