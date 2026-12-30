/// Enumerations stored in the database as text (their [Enum.name]).
///
/// Renaming a value requires a database migration; adding one does not.
library;

/// How close two paints are (PaintMatch).
enum MatchConfidence { exact, close, approximate }

/// Where a paint match comes from (PaintMatch).
enum MatchSource { manufacturer, community, personal }

/// Progress of a kit (Kit). Not started kits form the box stash; a kit is
/// prepared (manual, colours, sprues, steps) before it is launched.
/// Stored by name: new values need no migration.
enum KitStatus { notStarted, preparing, inProgress, finished }

/// How a kit's parts are numbered (brick 7c): per sprue ("B28", parts A1 to
/// A30 created with the sprue) or by a plain number unique in the kit
/// (Revell: "26"). Stored by name.
enum PartNumbering { bySprue, plain }

/// What a box drawn over a manual page marks (PageMarker), for training the
/// marker detector (spec 7.1). Stored by name: new values need no migration.
enum MarkerKind {
  /// A step number: black box with a white number (Platz), outlined digits
  /// (Revell).
  stepNumber,

  /// The frame of a step (Revell).
  stepFrame,

  /// A part reference: "B28", or a number in a circle, triangle or square.
  partLabel,

  /// A colour mark: a numbered black box (Platz), a letter flag (Revell).
  colourMarker,

  /// The tip of a Revell flag's chevron: the point it aims at.
  flagTip,

  /// A decal mark (case « DECAL n », circled number): set aside.
  decalMarker,

  /// A sub-assembly number (large bold number with no frame): set aside.
  subassembly,

  /// A step reference (circled ③, arrow « from step 3 »): the step takes up
  /// a sub-assembly built earlier (ergonomics lot 7, [StepLinks]).
  stepRef,
}

/// What a step of the manual is (brick 10): an assembly step, or the final
/// marking of a scheme (decals laid on the whole of one or more pages).
enum StepKind { assembly, marking }

/// Number given to the first marking step of a kit: marking steps are never
/// numbered among the assembly steps (1 to N, renumbered through negative
/// numbers).
const markingStepBase = 100000;

/// Where a decal sheet comes from (brick 10): the kit's box, or bought on
/// its own (an aftermarket sheet, kept in the stock).
enum DecalSheetOrigin { kit, aftermarket }

/// Stock state of an aftermarket decal sheet (brick 10d).
enum DecalSheetState { fresh, started, usedUp }

/// Where a decal stands on the workbench (brick 10c).
enum DecalState { todo, applied, damaged }

/// What became of a damaged decal (brick 10c).
enum DecalDamageOutcome { replaced, painted, ignored }

/// Kind of a consumable in the stock (brick 10d): the decal needs are met by
/// any product of the right kind.
enum ConsumableKind { none, glossVarnish, mattVarnish, decalSoftener }

/// How the colours of a placement came to be set in a variant.
enum VariantPlacementOrigin {
  /// Shared out: a colour with several targets (brick 9b).
  split,

  /// Touched up by hand.
  edit,
}
