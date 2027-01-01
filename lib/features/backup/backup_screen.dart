import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/section_page.dart';
import 'backup_controller.dart';
import 'backup_errors.dart';
import 'backup_log.dart';
import 'backup_manifest.dart';
import 'backup_service.dart';

/// Section of the navigation rail (lot 18a): saves every kit, page, photo
/// and pot in one file. Restoring (18b) will take the right half.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  /// Android's picker or share menu is open, or the file is being copied.
  bool _delivering = false;

  /// The dialog keeps Eric from changing the data meanwhile.
  Future<void> _start() async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final dialog = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ProgressDialog(),
    );
    navigator.push(dialog);
    await ref.read(backupControllerProvider.notifier).start();
    if (dialog.isActive) navigator.removeRoute(dialog);
  }

  Future<void> _deliver(BackupDelivery delivery) async {
    setState(() => _delivering = true);
    final notice = await ref
        .read(backupControllerProvider.notifier)
        .deliver(delivery);
    if (!mounted) return;
    setState(() => _delivering = false);
    if (notice != null) ScaffoldMessenger.of(context).showNotice(notice);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(backupControllerProvider);
    final style = context.nuancier;
    return SectionPage(
      title: 'Sauvegarde',
      subtitle:
          'Toutes vos données dans un seul fichier : maquettes, notices, '
          'photos, stock et nuancier.',
      child: Align(
        alignment: Alignment.topLeft,
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: style.surface,
                border: Border.all(color: style.outline),
                borderRadius: BorderRadius.circular(NuancierMetrics.radius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Facts(),
                  const SizedBox(height: 24),
                  switch (state) {
                    BackupReady(:final result) => _Ready(
                      result: result,
                      onDeliver: _delivering ? null : _deliver,
                      onAgain: _delivering ? null : _start,
                    ),
                    _ => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state case BackupFailed(:final message)) ...[
                          _Message(
                            icon: Icons.error_outline,
                            color: style.missing,
                            text: message,
                          ),
                          const SizedBox(height: NuancierMetrics.gapL),
                        ],
                        SwatchButton(
                          label: 'Sauvegarder',
                          icon: Icons.save_outlined,
                          onPressed: state is BackupRunning ? null : _start,
                        ),
                      ],
                    ),
                  },
                  const SizedBox(height: 24),
                  Text(
                    'Gardez ce fichier ailleurs que sur la tablette : sur le '
                    'PC, un Drive ou une clé USB.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: style.mutedText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Last backup, and what a backup would hold now.
class _Facts extends ConsumerWidget {
  const _Facts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastBackupProvider);
    final content = ref.watch(backupContentProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Fact(
          label: 'Dernière sauvegarde',
          value: last.hasValue
              ? lastBackupText(last.value, DateTime.now())
              : '…',
        ),
        const SizedBox(height: NuancierMetrics.gapL),
        _Fact(
          label: 'Contenu',
          value: switch (content) {
            AsyncValue(:final value?) =>
              '${countsText(value.counts)}, '
                  'environ ${megabytes(value.bytes)}',
            AsyncValue(hasError: true) => 'lecture impossible',
            _ => '…',
          },
        ),
      ],
    );
  }
}

/// "7 maquettes, 91 pages, 31 pots".
String countsText(BackupCounts counts) => [
  plural(counts.kits, 'maquette'),
  plural(counts.pages, 'page'),
  plural(counts.pots, 'pot'),
].join(', ');

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: context.nuancier.mutedText,
          ),
        ),
        const SizedBox(height: NuancierMetrics.gapXs),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// The file is complete and checked: where should it go?
class _Ready extends StatelessWidget {
  const _Ready({
    required this.result,
    required this.onDeliver,
    required this.onAgain,
  });

  final BackupResult result;

  /// Null while a delivery is under way.
  final void Function(BackupDelivery)? onDeliver;
  final VoidCallback? onAgain;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final missing = result.manifest.missing;
    final deliver = onDeliver;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (missing.isEmpty)
          _Message(
            icon: Icons.check_circle_outline,
            color: style.inStock,
            text: 'Sauvegarde prête et vérifiée (${megabytes(result.size)})',
          )
        else
          _Message(
            icon: Icons.warning_amber,
            color: style.opened,
            text: missingText(missing),
          ),
        const SizedBox(height: NuancierMetrics.gapXs),
        Text(
          result.file.uri.pathSegments.last,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: style.mutedText),
        ),
        const SizedBox(height: NuancierMetrics.gapL),
        Wrap(
          spacing: NuancierMetrics.gapL,
          runSpacing: NuancierMetrics.gapS,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SwatchButton(
              label: 'Enregistrer sur la tablette',
              icon: Icons.folder_outlined,
              onPressed: deliver == null
                  ? null
                  : () => deliver(BackupDelivery.saved),
            ),
            UnderlineButton(
              label: 'Partager',
              icon: Icons.share_outlined,
              onPressed: deliver == null
                  ? null
                  : () => deliver(BackupDelivery.shared),
            ),
            UnderlineButton(label: 'Refaire', onPressed: onAgain),
          ],
        ),
      ],
    );
  }
}

/// "Sauvegarde faite, 2 images introuvables (Spitfire, Shelby GT 350 H)".
String missingText(List<MissingImage> missing) {
  final count = missing.length;
  final kits = {for (final image in missing) image.kit}.join(', ');
  return 'Sauvegarde faite, $count '
      '${count > 1 ? 'images introuvables' : 'image introuvable'} ($kits)';
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ProgressDialog extends ConsumerStatefulWidget {
  const _ProgressDialog();

  @override
  ConsumerState<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends ConsumerState<_ProgressDialog> {
  bool _cancelling = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(backupControllerProvider);
    final progress = state is BackupRunning ? state.progress : null;
    final style = context.nuancier;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Sauvegarde en cours'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_cancelling ? 'Annulation…' : progressText(progress)),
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
                    ref.read(backupControllerProvider.notifier).cancel();
                  },
          ),
        ],
      ),
    );
  }
}

/// "Fichier 34 sur 99", then "Vérification : 34 sur 99".
String progressText(BackupProgress? progress) => switch (progress) {
  null => 'Copie de la base…',
  (stage: BackupStage.writing, :final done, :final total) =>
    'Fichier $done sur $total',
  (stage: BackupStage.checking, :final done, :final total) =>
    'Vérification : $done sur $total',
};
