import 'package:material_ui/material_ui.dart';

import 'nuancier_buttons.dart';

/// Asks a yes/no question. Returns true only when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(width: 480, child: Text(message)),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context, false),
        ),
        SwatchButton(
          label: confirmLabel,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return yes ?? false;
}
