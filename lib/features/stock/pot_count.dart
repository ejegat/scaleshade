/// Pots of a stock item: closed and opened, counted (Eric, 2026-12-06).
library;

import '../../core/database/app_database.dart' show StockItem;
import '../../core/widgets/status_tag.dart';

extension StockItemPots on StockItem {
  /// Every pot Eric has of this item, closed and opened.
  int get total => closedCount + openedCount;
}

/// True when Eric has a pot of this item to paint with (closed or opened).
bool hasPot(StockItem? item) => item != null && item.total > 0;

String _pots(int n) => n > 1 ? '$n pots' : '$n pot';

/// Tone of the status tag next to [stockText]: at least one closed pot is in
/// stock, only opened ones is opened, none (or not in stock) is missing.
StatusTone stockTone(StockItem? item) => switch (item) {
  final i? when i.closedCount > 0 => StatusTone.inStock,
  final i? when i.openedCount > 0 => StatusTone.opened,
  _ => StatusTone.missing,
};

/// "1 pot fermé", "1 pot ouvert", "3 pots dont 1 ouvert", "2 pots fermés",
/// "vide" (the entry stays at 0 pot), or "pas en stock".
String stockText(StockItem? item) {
  if (item == null) return 'pas en stock';
  final total = item.total;
  if (total == 0) return 'vide';
  if (item.openedCount == 0) {
    return '${_pots(total)} fermé${total > 1 ? 's' : ''}';
  }
  if (item.closedCount == 0) {
    return '${_pots(total)} ouvert${total > 1 ? 's' : ''}';
  }
  final o = item.openedCount;
  return '${_pots(total)} dont $o ouvert${o > 1 ? 's' : ''}';
}
