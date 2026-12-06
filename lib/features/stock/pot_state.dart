/// The state of a stock item's pot (decided 2026-12-06: no pot count).
library;

import '../../core/database/app_database.dart' show PotState, StockItem;

export '../../core/database/app_database.dart' show PotState;

/// French name of a pot state.
extension PotStateLabel on PotState {
  String get label => switch (this) {
    PotState.closed => 'fermé',
    PotState.opened => 'ouvert',
    PotState.empty => 'vide',
  };
}

/// True when Eric has a pot of this item to paint with (closed or opened).
bool hasPot(StockItem? item) => item != null && item.state != PotState.empty;

/// "pot fermé", "pot ouvert", "vide", or "pas en stock".
String stockText(StockItem? item) => switch (item?.state) {
  null => 'pas en stock',
  PotState.closed => 'pot fermé',
  PotState.opened => 'pot ouvert',
  PotState.empty => 'vide',
};
