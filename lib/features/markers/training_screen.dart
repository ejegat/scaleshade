import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/list_table.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/section_page.dart';
import '../../core/widgets/status_tag.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import 'training_export.dart';
import 'training_overview.dart';

/// Section of the navigation rail (ergonomics lot 2): the manual pages
/// ready to train the marker detector, per kit, and their export.
class TrainingScreen extends ConsumerStatefulWidget {
  const TrainingScreen({super.key});

  @override
  ConsumerState<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends ConsumerState<TrainingScreen> {
  void _notice(String text) => ScaffoldMessenger.of(context).showNotice(text);

  /// Zips the ready pages of every kit and opens the share menu.
  Future<void> _export() async {
    final db = ref.read(databaseProvider);
    final store = await ref.read(photoStoreProvider.future);
    if (!mounted) return;
    final navigator = Navigator.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 24),
              Expanded(child: Text('Préparation de l’export…')),
            ],
          ),
        ),
      ),
    );
    TrainingExportSummary? summary;
    Object? failure;
    try {
      summary = await exportTrainingData(
        db: db,
        store: store,
        folder: await getTemporaryDirectory(),
      );
    } catch (e) {
      failure = e;
    }
    navigator.pop();
    if (!mounted) return;
    if (failure != null || summary == null) {
      _notice('L’export a échoué : ${failure ?? 'aucune image trouvée'}.');
      return;
    }
    final text =
        '${plural(summary.pages, 'page')}, '
        '${plural(summary.boxes, 'repère')}, '
        '${plural(summary.kits, 'maquette')}';
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(summary.file.path, mimeType: 'application/zip')],
        subject: 'Repères ScaleShade',
        text: 'Repères ScaleShade pour l’entraînement : $text.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(trainingOverviewProvider);
    final kits = overview.value ?? const <KitTrainingSummary>[];
    final ready = kits.fold(0, (sum, k) => sum + k.readyPages);
    final complete = kits.where((k) => k.complete).length;
    return SectionPage(
      title: 'Apprentissage',
      subtitle:
          'Pages de notice prêtes pour entraîner le détecteur de repères, '
          'tirées de ta saisie des pastilles.',
      action: SwatchButton(
        label: ready == 0
            ? 'Exporter (.zip)'
            : 'Exporter ${plural(ready, 'page')} (.zip)',
        icon: Icons.ios_share,
        onPressed: ready == 0 ? null : _export,
      ),
      child: switch (overview) {
        AsyncValue(hasValue: false, :final error?) => Center(
          child: Text('Lecture impossible : $error'),
        ),
        AsyncValue(hasValue: true) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            _Counters(ready: ready, complete: complete),
            const SizedBox(height: 24),
            Expanded(child: _KitsTable(kits: kits)),
            const SizedBox(height: 16),
            const Text(
              'Une page est prête quand toutes ses étapes sont vérifiées dans '
              'l’onglet Pastilles. Une page qui ne contient que le tableau des '
              'couleurs est prête quand le tableau n’a plus de ligne à '
              'vérifier. L’export contient les pages prêtes de toutes les '
              'maquettes. Depuis la version 7, il contient aussi les renvois '
              'd’étape (classe step_ref) : réexportez après les avoir posés.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Ready pages, complete notices and the way to the advised count.
class _Counters extends StatelessWidget {
  const _Counters({required this.ready, required this.complete});

  final int ready;
  final int complete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = context.nuancier;
    Widget counter(int value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: textTheme.headlineLarge?.copyWith(
            fontSize: 30,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(label, style: TextStyle(fontSize: 13, color: style.mutedText)),
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        counter(ready, ready > 1 ? 'pages prêtes' : 'page prête'),
        const SizedBox(width: 48),
        counter(
          complete,
          complete > 1 ? 'notices complètes' : 'notice complète',
        ),
        const SizedBox(width: 48),
        SizedBox(
          width: 320,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (complete / advisedCompleteNotices).clamp(0.0, 1.0),
                  minHeight: 8,
                  color: style.ink,
                  backgroundColor: style.outline,
                  semanticsLabel: 'Notices complètes',
                  semanticsValue: '$complete sur $advisedCompleteNotices',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '10 à 20 notices complètes conseillées pour un premier '
                'entraînement',
                style: TextStyle(fontSize: 13, color: style.mutedText),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What is left to enter on a kit's notice, in a few words.
String leftToDo(KitTrainingSummary k) {
  final parts = [
    if (k.tableRowsToCheck > 0)
      'tableau des couleurs : '
          '${plural(k.tableRowsToCheck, 'ligne')} à vérifier',
    if (k.noSteps) 'étapes pas encore découpées',
    if (k.stepsToCheck > 0) '${plural(k.stepsToCheck, 'étape')} à vérifier',
    if (k.partsWithoutBox > 0)
      '${plural(k.partsWithoutBox, 'pièce')} sans repère encadré',
    if (k.stepsWithoutNumber > 0)
      '${plural(k.stepsWithoutNumber, 'numéro')} d’étape à encadrer',
  ];
  return parts.join(' ; ');
}

class _KitsTable extends StatelessWidget {
  const _KitsTable({required this.kits});

  final List<KitTrainingSummary> kits;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    return ListTable(
      columns: const [
        TableColumn('Maquette'),
        TableColumn('Pages prêtes', width: 130),
        TableColumn('Reste à faire'),
        TableColumn('', width: 120),
      ],
      rowCount: kits.length,
      footer: kits.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Aucune notice importée pour l’instant : importez les pages '
                'd’une maquette dans son onglet Notice.',
                style: TextStyle(color: style.mutedText),
              ),
            )
          : null,
      cellsOf: (i) {
        final k = kits[i];
        final next = k.noSteps ? PrepStep.steps : PrepStep.placements;
        return [
          Text.rich(
            TextSpan(
              text: k.kit.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
              children: [
                if (k.kit.manufacturer.isNotEmpty)
                  TextSpan(
                    text: ' · ${k.kit.manufacturer}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: style.mutedText,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: Text(
              '${k.readyPages} / ${k.shownTotal}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: k.complete
                ? const StatusTag(
                    tone: StatusTone.inStock,
                    label: 'notice complète',
                  )
                : Text(
                    leftToDo(k),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
          ),
          if (k.complete)
            const SizedBox()
          else
            Align(
              alignment: Alignment.centerRight,
              child: UnderlineButton(
                label: next.label,
                onPressed: () => openKitTab(context, k.kit.id, next),
              ),
            ),
        ];
      },
    );
  }
}
