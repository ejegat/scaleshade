/// Enumerations stored in the database as text (their [Enum.name]).
///
/// Renaming a value requires a database migration; adding one does not.
library;

/// How close two paints are (PaintMatch).
enum MatchConfidence { exact, close, approximate }

/// Where a paint match comes from (PaintMatch).
enum MatchSource { manufacturer, community, personal }

/// Why a line is on the shopping list (ShoppingItem).
enum ShoppingOrigin {
  /// Missing colour found by a kit's colour review.
  review,

  /// "Racheter ?" prompt after the stock ran out.
  restock,

  /// Added by hand.
  manual,
}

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
}
