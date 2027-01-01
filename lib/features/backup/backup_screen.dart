import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/section_page.dart';
import 'backup_controller.dart';
import 'backup_errors.dart';
import 'backup_log.dart';
import 'backup_manifest.dart';
import 'backup_parts.dart';
import 'backup_service.dart';
import 'restore_pane.dart';
import 'work_dialog.dart';

/// Section of the navigation rail (lot 18a): saves every kit, page, photo
/// and pot in one file on the left, restores such a file on the right (18b).
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  /// Android's picker or share menu is open, or the file is being copied.
  bool _delivering = false;

  Future<void> _start() => showWhileWorking(
    context,
    title: 'Sauvegarde en cours',
    waiting: 'Copie de la base…',
    progress: (ref) => switch (ref.watch(backupControllerProvider)) {
      BackupRunning(:final progress) => progress,
      _ => null,
    },
    onCancel: () => ref.read(backupControllerProvider.notifier).cancel(),
    work: () => ref.read(backupControllerProvider.notifier).start(),
  );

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final save = BackupPane(
            title: 'Sauvegarder',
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
                      BackupMessage(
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
                'Gardez ce fichier ailleurs que sur la tablette : sur le PC, '
                'un Drive ou une clé USB.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: style.mutedText),
              ),
            ],
          );
          const restore = RestorePane();
          return SingleChildScrollView(
            child: constraints.maxWidth < 840
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [save, const SizedBox(height: 24), restore],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: save),
                      const SizedBox(width: 24),
                      const Expanded(child: restore),
                    ],
                  ),
          );
        },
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
        BackupFact(
          label: 'Dernière sauvegarde',
          value: last.hasValue
              ? lastBackupText(last.value, DateTime.now())
              : '…',
        ),
        const SizedBox(height: NuancierMetrics.gapL),
        BackupFact(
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
          BackupMessage(
            icon: Icons.check_circle_outline,
            color: style.inStock,
            text: 'Sauvegarde prête et vérifiée (${megabytes(result.size)})',
          )
        else
          BackupMessage(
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
