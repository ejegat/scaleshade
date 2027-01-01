import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';
import 'backup_isolate.dart';

/// Shows a progress dialog while [work] runs: it keeps Eric from changing
/// the data meanwhile. [progress] is read at every rebuild.
Future<T> showWhileWorking<T>(
  BuildContext context, {
  required String title,
  required String waiting,
  required BackupProgress? Function(WidgetRef ref) progress,
  required VoidCallback onCancel,
  required Future<T> Function() work,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WorkDialog(
      title: title,
      waiting: waiting,
      progress: progress,
      onCancel: onCancel,
    ),
  );
  navigator.push(dialog);
  try {
    return await work();
  } finally {
    if (dialog.isActive) navigator.removeRoute(dialog);
  }
}

class _WorkDialog extends ConsumerStatefulWidget {
  const _WorkDialog({
    required this.title,
    required this.waiting,
    required this.progress,
    required this.onCancel,
  });

  final String title;

  /// Shown until the first file is done.
  final String waiting;
  final BackupProgress? Function(WidgetRef ref) progress;
  final VoidCallback onCancel;

  @override
  ConsumerState<_WorkDialog> createState() => _WorkDialogState();
}

class _WorkDialogState extends ConsumerState<_WorkDialog> {
  bool _cancelling = false;

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress(ref);
    final style = context.nuancier;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _cancelling
                    ? 'Annulation…'
                    : progress == null
                    ? widget.waiting
                    : progressText(progress),
              ),
              const SizedBox(height: NuancierMetrics.gapL),
              LinearProgressIndicator(
                value: progress == null ? null : progress.done / progress.total,
                minHeight: 8,
                color: style.ink,
                backgroundColor: style.outline,
              ),
            ],
          ),
        ),
        actions: [
          UnderlineButton(
            label: 'Annuler',
            onPressed: _cancelling
                ? null
                : () {
                    setState(() => _cancelling = true);
                    widget.onCancel();
                  },
          ),
        ],
      ),
    );
  }
}

/// "Fichier 34 sur 99", "Vérification : 34 sur 99".
String progressText(BackupProgress progress) => switch (progress) {
  (stage: BackupStage.writing, :final done, :final total) =>
    'Fichier $done sur $total',
  (stage: BackupStage.checking, :final done, :final total) =>
    'Vérification : $done sur $total',
  (stage: BackupStage.extracting, :final done, :final total) =>
    'Extraction : $done sur $total',
};
