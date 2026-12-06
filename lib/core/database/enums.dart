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
