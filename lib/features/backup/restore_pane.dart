import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/nuancier_buttons.dart';
import 'backup_controller.dart';
import 'backup_manifest.dart';
import 'backup_parts.dart';
import 'restore_controller.dart';
import 'work_dialog.dart';

/// Right half of the Sauvegarde screen (lot 18b): choose a backup, compare
/// it with the tablet, put it in place, and come back while possible.
class RestorePane extends ConsumerStatefulWidget {
  const RestorePane({super.key});

  @override
  ConsumerState<RestorePane> createState() => _RestorePaneState();
}

class _RestorePaneState extends ConsumerState<RestorePane> {
  bool _busy = false;

  RestoreController get _controller =>
      ref.read(restoreControllerProvider.notifier);

  Future<T> _whileWorking<T>(
    String title,
    String waiting,
    Future<T> Function() work,
  ) => showWhileWorking(
    context,
    title: title,
    waiting: waiting,
    progress: (ref) => switch (ref.watch(restoreControllerProvider)) {
      RestoreWorking(:final progress) => progress,
      _ => null,
    },
    onCancel: _controller.cancel,
    work: work,
  );

  Future<void> _choose() async {
    setState(() => _busy = true);
    try {
      await _restore();
    } finally {
      // After a restore this screen is gone.
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final controller = _controller;
    final file = await controller.pick();
    if (file == null) return;
    if (!mounted) return controller.discard(file);
    final candidate = await _whileWorking(
      'Contrôle de la sauvegarde',
      'Ouverture du fichier…',
      () => controller.inspect(file),
    );
    if (candidate == null) return;
    final here = (await ref.read(backupContentProvider.future)).counts;
    final restoredAt = await ref.read(restoredAtProvider.future);
    if (!mounted) return controller.discard(file);
    // Nothing to lose on a new installation: no comparison.
    final empty = here.kits == 0 && here.pots == 0 && restoredAt == null;
    final confirmed =
        empty ||
        await showDialog<bool>(
              context: context,
              builder: (_) => _CompareDialog(
                here: here,
                manifest: candidate.manifest,
                restoredAt: restoredAt,
              ),
            ) ==
            true;
    if (!confirmed || !mounted) return controller.discard(file);
    final ready = await _whileWorking(
      'Restauration',
      'Préparation…',
      () => controller.prepare(candidate),
    );
    if (ready) await controller.replace();
  }

  Future<void> _undo(DateTime restoredAt) async {
    final controller = _controller;
    final yes = await showConfirmDialog(
      context,
      title: 'Revenir aux données d’avant ?',
      message:
          'Tout ce que vous avez saisi depuis la restauration du '
          '${dateAndHour(restoredAt)} sera perdu.',
      confirmLabel: 'Revenir aux données d’avant',
    );
    if (yes) await controller.undo();
  }

  Future<void> _keep() async {
    final controller = _controller;
    final yes = await showConfirmDialog(
      context,
      title: 'Libérer la place ?',
      message:
          'Les données d’avant la restauration seront effacées : il ne sera '
          'plus possible d’y revenir.',
      confirmLabel: 'Libérer la place',
    );
    if (yes) await controller.keep();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(restoreControllerProvider);
    final restoredAt = ref.watch(restoredAtProvider).value;
    final style = context.nuancier;
    return BackupPane(
      title: 'Restaurer',
      children: [
        Text(
          'Remplace toutes les données de la tablette par celles d’un fichier '
          'de sauvegarde.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: style.mutedText),
        ),
        const SizedBox(height: NuancierMetrics.gapL),
        if (state case RestoreFailed(:final message)) ...[
          BackupMessage(
            icon: Icons.error_outline,
            color: style.missing,
            text: message,
          ),
          const SizedBox(height: NuancierMetrics.gapL),
        ],
        UnderlineButton(
          label: 'Choisir une sauvegarde…',
          icon: Icons.folder_open_outlined,
          onPressed: _busy ? null : _choose,
        ),
        if (restoredAt != null) ...[
          const SizedBox(height: 24),
          Divider(height: 1, color: style.outline),
          const SizedBox(height: 24),
          BackupMessage(
            icon: Icons.history,
            color: style.inStock,
            text: 'Restauré le ${dateAndHour(restoredAt)}',
          ),
          const SizedBox(height: NuancierMetrics.gapS),
          Text(
            'Les données d’avant sont encore sur la tablette.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: style.mutedText),
          ),
          const SizedBox(height: NuancierMetrics.gapM),
          Wrap(
            spacing: NuancierMetrics.gapL,
            runSpacing: NuancierMetrics.gapS,
            children: [
              UnderlineButton(
                label: 'Tout est bon, libérer la place',
                onPressed: _busy ? null : _keep,
              ),
              UnderlineButton(
                label: 'Revenir aux données d’avant',
                onPressed: _busy ? null : () => _undo(restoredAt),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// What is on the tablet on the left, what would replace it on the right.
class _CompareDialog extends StatelessWidget {
  const _CompareDialog({
    required this.here,
    required this.manifest,
    required this.restoredAt,
  });

  final BackupCounts here;
  final BackupManifest manifest;
  final DateTime? restoredAt;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final textTheme = Theme.of(context).textTheme;
    final missing = manifest.missing.length;
    TableRow row(String label, String left, String right) => TableRow(
      children: [
        for (final (i, text) in [label, left, right].indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: NuancierMetrics.gapS),
            child: Text(
              text,
              style: i == 0
                  ? textTheme.bodyMedium?.copyWith(color: style.mutedText)
                  : textTheme.bodyLarge?.copyWith(
                      fontWeight: label.isEmpty ? FontWeight.w600 : null,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
            ),
          ),
      ],
    );
    return AlertDialog(
      title: const Text('Remplacer les données ?'),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Table(
                columnWidths: const {0: FlexColumnWidth(0.7)},
                children: [
                  row('', 'Sur la tablette', 'Dans la sauvegarde'),
                  row('Date', 'aujourd’hui', dateAndHour(manifest.createdAt)),
                  row('Build', '$appBuild', '${manifest.appBuild}'),
                  row('Maquettes', '${here.kits}', '${manifest.counts.kits}'),
                  row('Pages', '${here.pages}', '${manifest.counts.pages}'),
                  row('Pots', '${here.pots}', '${manifest.counts.pots}'),
                ],
              ),
              const SizedBox(height: NuancierMetrics.gapL),
              if (missing > 0) ...[
                Text(
                  missing > 1
                      ? '$missing images manquaient déjà à cette sauvegarde.'
                      : 'Une image manquait déjà à cette sauvegarde.',
                ),
                const SizedBox(height: NuancierMetrics.gapS),
              ],
              const Text(
                'Les données de la tablette seront gardées à part, pour '
                'pouvoir y revenir.',
              ),
              if (restoredAt case final at?) ...[
                const SizedBox(height: NuancierMetrics.gapS),
                Text(
                  'Celles d’avant la restauration du ${dateAndHour(at)} '
                  'seront effacées.',
                  style: TextStyle(color: style.missing),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context, false),
        ),
        SwatchButton(
          label: 'Remplacer les données de la tablette',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}
