import 'package:material_ui/material_ui.dart';

/// How long a notice stays on screen, undo button included.
const noticeDuration = Duration(seconds: 6);

/// The app's single way to show a bottom notice (snack bar).
///
/// Flutter keeps a snack bar with an action on screen until it is closed
/// (`persist` defaults to true then); every notice here disappears on its own.
extension NoticeBar on ScaffoldMessengerState {
  /// Replaces the current notice with [text], with an « Annuler » button
  /// when [onUndo] is given.
  void showNotice(String text, {VoidCallback? onUndo}) {
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        content: Text(text),
        duration: noticeDuration,
        persist: false,
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Annuler', onPressed: onUndo),
      ),
    );
  }
}
