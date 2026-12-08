import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';
import '../widgets/nuancier_buttons.dart';
import '../widgets/nuancier_tile.dart';
import 'export_document.dart';

/// Asks in which format to share a document (PDF by default). [summary]
/// says what the file will hold. Null when cancelled.
Future<ExportFormat?> showExportDialog(
  BuildContext context, {
  required String title,
  required String summary,
}) => showDialog<ExportFormat>(
  context: context,
  builder: (_) => _ExportDialog(title: title, summary: summary),
);

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.title, required this.summary});

  final String title;
  final String summary;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  /// Kept while the app runs: the last format chosen.
  static var _last = ExportFormat.pdf;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = context.nuancier.mutedText;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.summary,
              style: text.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: NuancierMetrics.gapL),
            for (final format in ExportFormat.values)
              Padding(
                padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
                child: NuancierTile(
                  selected: format == _last,
                  onTap: () => setState(() => _last = format),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: NuancierMetrics.gapL,
                      vertical: NuancierMetrics.gapM,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          format == ExportFormat.pdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.notes,
                        ),
                        const SizedBox(width: NuancierMetrics.gapM),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                format.label,
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                format.hint,
                                style: text.bodySmall?.copyWith(color: muted),
                              ),
                            ],
                          ),
                        ),
                        if (format == _last) const Icon(Icons.check),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(
          label: 'Partager',
          icon: Icons.ios_share,
          onPressed: () => Navigator.pop(context, _last),
        ),
      ],
    );
  }
}
