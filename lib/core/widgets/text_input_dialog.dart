import 'package:material_ui/material_ui.dart';

/// Asks for one line of text. Returns the trimmed text, or null if cancelled
/// or empty.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String confirmLabel = 'Valider',
}) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (context) {
      void submit() => Navigator.pop(context, controller.text.trim());
      return AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: label),
            onSubmitted: (_) => submit(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(onPressed: submit, child: Text(confirmLabel)),
        ],
      );
    },
  );
  controller.dispose();
  return (result == null || result.isEmpty) ? null : result;
}
