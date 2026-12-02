import '../../core/database/app_database.dart';

/// Short description of a stock line's pots, as on screen 9: "neufs",
/// "dont 1 ouvert", "ouvert · aucun d'avance"…
///
/// [warning] is true when the line needs attention: no pot left, or a usual
/// colour without a new pot in reserve.
({String text, bool warning}) potStatus(StockItem item) {
  final pots = item.potCount;
  final open = item.openCount;
  if (pots == 0) return (text: 'épuisé', warning: true);

  final String text;
  if (open == 0) {
    text = pots > 1 ? 'neufs' : 'neuf';
  } else if (open >= pots) {
    text = pots > 1 ? 'ouverts' : 'ouvert';
  } else {
    text = 'dont $open ouvert${open > 1 ? 's' : ''}';
  }
  final noReserve = item.isUsual && open >= pots;
  return (
    text: noReserve ? "$text · aucun d'avance" : text,
    warning: noReserve,
  );
}
