import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'nuancier_buttons.dart';

/// Asks for one line of text. Returns the trimmed text, or null if cancelled
/// or empty.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String confirmLabel = 'Valider',
  String initialValue = '',
  bool digitsOnly = false,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(
      title: title,
      label: label,
      confirmLabel: confirmLabel,
      initialValue: initialValue,
      digitsOnly: digitsOnly,
    ),
  );
  return (result == null || result.isEmpty) ? null : result;
}

/// Owns its text controller so it is disposed only once the dialog has left
/// the screen (the closing animation still rebuilds the text field).
class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.initialValue,
    required this.digitsOnly,
  });

  final String title;
  final String label;
  final String confirmLabel;
  final String initialValue;

  /// A number: digit keyboard, nothing else typed.
  final bool digitsOnly;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: widget.digitsOnly
              ? TextCapitalization.none
              : TextCapitalization.words,
          keyboardType: widget.digitsOnly ? TextInputType.number : null,
          inputFormatters: widget.digitsOnly
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          decoration: InputDecoration(labelText: widget.label),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(label: widget.confirmLabel, onPressed: _submit),
      ],
    );
  }
}
