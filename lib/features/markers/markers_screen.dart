import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/nuancier_buttons.dart';

// Only these: the database's Paint class would hide Flutter's Paint.
import '../../core/database/app_database.dart'
    show ManualPage, MarkerKind, PageMarker;
import '../../core/database/database_provider.dart';
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../kits/kit_repository.dart';
import '../manual/manual_repository.dart';
import '../steps/step_repository.dart' show ZoneRect;
import '../steps/zone_editor.dart';
import 'marker_repository.dart';
import 'training_export.dart';

/// Colour of each kind of marker on the page (orange stays for the
/// selection).
const markerColours = {
  MarkerKind.stepNumber: Color(0xFF7B3FD0),
  MarkerKind.stepFrame: Color(0xFF6E7B85),
  MarkerKind.partLabel: Color(0xFF1E6FD9),
  MarkerKind.colourMarker: Color(0xFF1E9E55),
  MarkerKind.flagTip: Color(0xFF00A5B5),
  MarkerKind.decalMarker: Color(0xFF9C6B4E),
  MarkerKind.subassembly: Color(0xFFD0217A),
};

/// The markers of the manual's pages, boxed one by one to train the
/// marker detector (brick 7e): the reading proposes boxes, Eric checks
/// them, draws the missing ones and marks the page as entirely checked.
class MarkersScreen extends ConsumerStatefulWidget {
  const MarkersScreen({super.key, required this.kitId, this.initialPageId});

  final int kitId;
  final int? initialPageId;

  @override
  ConsumerState<MarkersScreen> createState() => _MarkersScreenState();
}

class _MarkersScreenState extends ConsumerState<MarkersScreen> {
  int? _pageId;
  int? _selectedId;
  MarkerKind _kind = MarkerKind.colourMarker;

  /// Pages whose proposals were asked for, once each.
  final _proposed = <int>{};

  MarkerRepository get _repo => ref.read(markerRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _pageId = widget.initialPageId;
  }

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  /// The reading's boxes, proposed the first time a page is shown.
  void _proposeOnce(ManualPage page) {
    if (!_proposed.add(page.id)) return;
    _repo.propose(page.id);
  }

  void _openPage(int pageId) => setState(() {
    _pageId = pageId;
    _selectedId = null;
  });

  Future<void> _chooseKind(MarkerKind kind, PageMarker? selected) async {
    setState(() => _kind = kind);
    if (selected != null && selected.kind != kind) {
      await _repo.setKind(selected.id, kind);
    }
  }

  Future<void> _delete(PageMarker marker) async {
    setState(() => _selectedId = null);
    await _repo.delete(marker.id);
    _snack(
      'Repère retiré.',
      action: SnackBarAction(
        label: 'Annuler',
        onPressed: () => _repo.restore(marker),
      ),
    );
  }

  Future<void> _setVerified(ManualPage page, bool verified) async {
    try {
      await _repo.setVerified(page.id, verified);
    } on ProposedMarkersLeft catch (e) {
      _snack(
        'Encore ${plural(e.count, 'repère')} proposé'
        '${e.count > 1 ? 's' : ''} à vérifier sur cette page.',
      );
    }
  }

  /// Zips the checked pages of every kit and opens the share menu.
  Future<void> _export() async {
    final db = ref.read(databaseProvider);
    final store = await ref.read(photoStoreProvider.future);
    final verified = await countVerifiedPages(db);
    if (!mounted) return;
    if (verified == 0) {
      _snack(
        'Aucune page vérifiée pour l’instant : marquez d’abord une page '
        '« entièrement vérifiée ».',
      );
      return;
    }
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
      _snack('L’export a échoué : ${failure ?? 'aucune image trouvée'}.');
      return;
    }
    final text =
        '${plural(summary.pages, 'page')} vérifiée'
        '${summary.pages > 1 ? 's' : ''}, '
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
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final pages =
        ref.watch(manualPagesProvider(widget.kitId)).value ??
        const <ManualPage>[];
    final byPage =
        ref.watch(kitMarkersProvider(widget.kitId)).value ??
        const <int, List<PageMarker>>{};
    final store = ref.watch(photoStoreProvider).value;
    final page =
        pages.where((p) => p.id == _pageId).firstOrNull ?? pages.firstOrNull;
    if (page != null) _proposeOnce(page);
    final markers = page == null
        ? const <PageMarker>[]
        : byPage[page.id] ?? const <PageMarker>[];
    final selected = markers.where((m) => m.id == _selectedId).firstOrNull;
    final verifiedCount = pages.where((p) => p.verifiedAt != null).length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header(kit?.name ?? '', verifiedCount, pages.length),
            const Divider(height: 1, color: AppColors.borderLight),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 190,
                    child: _pageList(pages, byPage, page?.id),
                  ),
                  Expanded(
                    child: page == null || store == null
                        ? const Center(
                            child: Text(
                              'Importez d’abord la notice.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(16),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: ZoneEditor(
                                key: ValueKey(page.id),
                                page: page,
                                store: store,
                                zones: [
                                  for (final m in markers)
                                    (
                                      id: m.id,
                                      rect: (
                                        left: m.left,
                                        top: m.top,
                                        width: m.width,
                                        height: m.height,
                                      ),
                                      label: markerKindLabel(m.kind),
                                      proposed: m.isProposed,
                                      group: m.kind.index,
                                    ),
                                ],
                                selectedZoneId: _selectedId,
                                tool: StepTool.draw,
                                minSide: 0.003,
                                maxZoom: 12,
                                zoneColor: (group) =>
                                    markerColours[MarkerKind.values[group]]!,
                                onSelect: (id) => setState(() {
                                  _selectedId = id;
                                  final kind = markers
                                      .where((m) => m.id == id)
                                      .firstOrNull
                                      ?.kind;
                                  if (kind != null) _kind = kind;
                                }),
                                onCreate: (ZoneRect rect) async {
                                  final id = await _repo.add(
                                    page.id,
                                    _kind,
                                    rect,
                                  );
                                  if (mounted) {
                                    setState(() => _selectedId = id);
                                  }
                                },
                                onChange: (id, rect) => _repo.move(id, rect),
                              ),
                            ),
                          ),
                  ),
                  SizedBox(
                    width: 320,
                    child: page == null
                        ? const SizedBox()
                        : _panel(page, markers, selected),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(String kitName, int verified, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 24, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Retour',
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kitName,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                Text(
                  'Repères pour l’apprentissage',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
          ),
          Text(
            '$verified sur ${plural(total, 'page')} vérifiée'
            '${verified > 1 ? 's' : ''}',
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(width: 16),
          UnderlineButton(
            onPressed: _export,
            icon: Icons.ios_share,
            label: 'Exporter',
          ),
        ],
      ),
    );
  }

  Widget _pageList(
    List<ManualPage> pages,
    Map<int, List<PageMarker>> byPage,
    int? current,
  ) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final p in pages)
          ListTile(
            selected: p.id == current,
            selectedTileColor: AppColors.background,
            selectedColor: AppColors.text,
            onTap: () => _openPage(p.id),
            title: Text(
              'Page ${p.pageNumber}',
              style: TextStyle(
                fontWeight: p.id == current ? FontWeight.w600 : null,
              ),
            ),
            subtitle: Text(_pageState(p, byPage[p.id] ?? const [])),
            trailing: p.verifiedAt != null
                ? const Icon(Icons.check_circle, color: AppColors.inStockText)
                : null,
          ),
      ],
    );
  }

  static String _pageState(ManualPage page, List<PageMarker> markers) {
    if (page.verifiedAt != null) return 'vérifiée';
    final proposed = markers.where((m) => m.isProposed).length;
    if (proposed > 0) return '$proposed à vérifier';
    if (markers.isEmpty) return 'aucun repère';
    return plural(markers.length, 'repère');
  }

  Widget _panel(ManualPage page, List<PageMarker> markers, PageMarker? sel) {
    final proposed = [
      for (final m in markers)
        if (m.isProposed) m.id,
    ];
    final verified = page.verifiedAt != null;
    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  sel == null ? 'Repère à tracer' : 'Repère sélectionné',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                for (final kind in MarkerKind.values)
                  _KindButton(
                    kind: kind,
                    count: markers.where((m) => m.kind == kind).length,
                    selected: kind == _kind,
                    onTap: () => _chooseKind(kind, sel),
                  ),
                const SizedBox(height: 12),
                if (sel != null) ...[
                  Row(
                    children: [
                      if (sel.isProposed) ...[
                        UnderlineButton(
                          onPressed: () => _repo.validate([sel.id]),
                          icon: Icons.check,
                          label: 'Valider',
                        ),
                        const SizedBox(width: NuancierMetrics.gapL),
                      ],
                      UnderlineButton(
                        destructive: true,
                        onPressed: () => _delete(sel),
                        icon: Icons.delete_outline,
                        label: 'Retirer',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                const Text(
                  'Encadrez au stylet chaque repère de la page, de la sorte '
                  'choisie. Touchez une boîte pour la sélectionner : '
                  'changez sa sorte, tirez-la ou ses coins. Les boîtes en '
                  'pointillé viennent de la lecture : vérifiez-les. Deux '
                  'doigts : zoomer.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Une page vérifiée doit avoir tous ses repères encadrés : un '
                  'repère oublié apprendrait au détecteur à l’ignorer.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (proposed.isNotEmpty) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: UnderlineButton(
                      onPressed: () => _repo.validate(proposed),
                      icon: Icons.done_all,
                      label:
                          'Valider les ${plural(proposed.length, 'proposé')}',
                    ),
                  ),
                  const SizedBox(height: NuancierMetrics.gapS),
                ],
                if (verified)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: UnderlineButton(
                      onPressed: () => _setVerified(page, false),
                      icon: Icons.check_circle,
                      label: 'Page vérifiée · rouvrir',
                    ),
                  )
                else
                  SwatchButton(
                    onPressed: proposed.isEmpty && markers.isNotEmpty
                        ? () => _setVerified(page, true)
                        : null,
                    icon: Icons.verified_outlined,
                    label: 'Page entièrement vérifiée',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A kind of marker: its colour, name and how many the page has.
class _KindButton extends StatelessWidget {
  const _KindButton({
    required this.kind,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final MarkerKind kind;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colour = markerColours[kind]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.background : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          side: BorderSide(
            color: selected ? AppColors.text : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: 10),
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    border: Border.all(color: colour, width: 3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(markerKindLabel(kind))),
                Text(
                  count == 0 ? '' : '$count',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
