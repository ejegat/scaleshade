import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../kits/preparation.dart';
import '../../core/database/app_database.dart' show ColourTableRow, ManualPage;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/pill_button.dart';
import '../kits/kit_repository.dart';
import 'annotations.dart';
import 'crop_screen.dart';
import 'kit_header.dart';
import 'manual_repository.dart';
import 'page_canvas.dart';
import 'page_import.dart';
import '../placements/placement_repository.dart';
import '../placements/sprues_dialog.dart';
import '../reading/colour_table_repository.dart';
import '../reading/colour_table_screen.dart';
import '../steps/step_repository.dart';
import '../steps/steps_screen.dart';

/// Pen colours of the annotation layer.
const _penColors = [
  Color(0xFFD32F2F),
  Color(0xFFC4561F),
  Color(0xFFF2C200),
  Color(0xFF2E7D32),
  Color(0xFF1E5BB8),
  Color(0xFF1E2124),
];

/// Kit manual (screen 2): pages on the left, the selected page in the
/// middle with its stylus layer, annotation tools on the right.
class ManualScreen extends ConsumerStatefulWidget {
  const ManualScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends ConsumerState<ManualScreen> {
  int? _selectedId;
  DrawTool _tool = DrawTool.pen;
  Color _color = _penColors.first;
  bool _showLayer = true;
  bool _fingerDraws = false;

  /// Annotation layers being edited, by page id, and their undo history.
  final _strokes = <int, List<Stroke>>{};
  final _undo = <int, List<List<Stroke>>>{};

  ManualRepository get _repo => ref.read(manualRepositoryProvider);

  List<Stroke> _strokesOf(ManualPage page) =>
      _strokes.putIfAbsent(page.id, () => decodeStrokes(page.annotations));

  void _setStrokes(ManualPage page, List<Stroke> strokes, {bool undo = false}) {
    if (!undo) {
      (_undo[page.id] ??= []).add(_strokesOf(page));
    }
    setState(() => _strokes[page.id] = strokes);
    _repo.saveAnnotations(page.id, encodeStrokes(strokes));
  }

  void _undoLast(ManualPage page) {
    final history = _undo[page.id];
    if (history == null || history.isEmpty) return;
    _setStrokes(page, history.removeLast(), undo: true);
  }

  /// Runs an import, showing its progress once the picker has returned.
  Future<void> _import(
    Future<int> Function(PhotoStore store, ProgressCallback onProgress) job,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final store = await ref.read(photoStoreProvider.future);
    final progress = ValueNotifier('');
    var dialogOpen = false;
    void onProgress(String message) {
      progress.value = message;
      if (dialogOpen || !mounted) return;
      dialogOpen = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 20),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: progress,
                    builder: (_, text, _) => Text(text),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    String? message;
    try {
      final added = await job(store, onProgress);
      if (added > 0) {
        message = '${plural(added, 'page')} ajoutée${added > 1 ? 's' : ''}';
      }
    } on Exception catch (e) {
      message = 'Import impossible : $e';
    } finally {
      if (dialogOpen && mounted) Navigator.of(context).pop();
      progress.dispose();
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _importPhotos(ImageSource source) => _import(
    (store, onProgress) => importPhotos(
      source: source,
      kitId: widget.kitId,
      store: store,
      repo: _repo,
      onProgress: onProgress,
    ),
  );

  void _importPdf() => _import(
    (store, onProgress) => importPdf(
      kitId: widget.kitId,
      store: store,
      repo: _repo,
      onProgress: onProgress,
    ),
  );

  Future<void> _addMenu() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir des photos'),
              subtitle: const Text('Dans l’ordre des pages'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Importer un PDF'),
              onTap: () => Navigator.pop(context, 'pdf'),
            ),
          ],
        ),
      ),
    );
    switch (choice) {
      case 'camera':
        _importPhotos(ImageSource.camera);
      case 'gallery':
        _importPhotos(ImageSource.gallery);
      case 'pdf':
        _importPdf();
    }
  }

  Future<void> _crop(ManualPage page) async {
    final store = await ref.read(photoStoreProvider.future);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => CropScreen(
          page: page,
          store: store,
          hasZones: _zonesOn(page.id) > 0,
        ),
      ),
    );
    // The image may have changed and its layer been cleared.
    _strokes.remove(page.id);
    _undo.remove(page.id);
    if (mounted) setState(() {});
  }

  List<StepWithZones> get _steps =>
      ref.read(stepsProvider(widget.kitId)).value ?? const [];

  int _zonesOn(int pageId) =>
      [for (final s in _steps) ...s.zones]
          .where((z) => z.pageId == pageId)
          .length;

  /// Copies the page right after itself, e.g. to crop one step per page.
  Future<void> _duplicate(ManualPage page) async {
    final store = await ref.read(photoStoreProvider.future);
    final path = await store.copy(
      page.imagePath,
      folder: manualFolder(widget.kitId),
    );
    final id = await _repo.duplicatePage(page, imagePath: path);
    if (mounted) setState(() => _selectedId = id);
  }

  /// Deletes the whole manual so it can be imported again.
  Future<void> _reset(int pageCount) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Réinitialiser la notice ?',
      message:
          '${pageCount > 1 ? 'Les $pageCount pages' : 'La page'} et '
          '${pageCount > 1 ? 'leurs' : 'ses'} annotations seront supprimées'
          '${_steps.isEmpty ? '' : ', ainsi que le découpage des étapes'}. '
          'Vous pourrez réimporter la notice ensuite.',
      confirmLabel: 'Réinitialiser',
    );
    if (!yes || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final store = await ref.read(photoStoreProvider.future);
    await _repo.deleteAllPages(widget.kitId);
    _strokes.clear();
    _undo.clear();
    if (mounted) setState(() => _selectedId = null);
    messenger.showSnackBar(
      const SnackBar(content: Text('Notice réinitialisée')),
    );
    await store.deleteFolder(manualFolder(widget.kitId));
  }

  Future<void> _delete(ManualPage page) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer la page ${page.pageNumber} ?',
      message: _zonesOn(page.id) > 0
          ? 'La page, ses annotations et ses zones d’étapes seront '
                'supprimées.'
          : 'La page et ses annotations seront supprimées.',
      confirmLabel: 'Supprimer',
    );
    if (!yes) return;
    final store = await ref.read(photoStoreProvider.future);
    await _repo.deletePage(page);
    await store.delete(page.imagePath);
    _strokes.remove(page.id);
    _undo.remove(page.id);
    if (mounted) setState(() => _selectedId = null);
  }

  void _reorder(List<ManualPage> pages, int oldIndex, int newIndex) {
    // newIndex already accounts for the removed item (onReorderItem).
    final ids = [for (final p in pages) p.id];
    ids.insert(newIndex, ids.removeAt(oldIndex));
    _repo.reorder(widget.kitId, ids);
  }

  @override
  Widget build(BuildContext context) {
    final kits = ref.watch(kitsProvider);
    final kit = kits.value?.where((k) => k.id == widget.kitId).firstOrNull;
    if (kits.hasValue && kit == null) {
      // The kit was deleted from its form: leave its manual too.
      // Remove this very route: the kit form may still be on top of it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final route = ModalRoute.of(context);
        if (mounted && route != null && route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      });
      return const Scaffold();
    }
    final pages =
        ref.watch(manualPagesProvider(widget.kitId)).value ??
        const <ManualPage>[];
    final store = ref.watch(photoStoreProvider).value;
    // Keeps the step count of the "Découpage" button up to date.
    ref.watch(stepsProvider(widget.kitId));
    final selected =
        pages.where((p) => p.id == _selectedId).firstOrNull ??
        pages.firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (kit != null) KitHeader(kit: kit, current: PrepStep.notice),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PagesColumn(
                    pages: pages,
                    store: store,
                    selectedId: selected?.id,
                    onSelect: (page) => setState(() => _selectedId = page.id),
                    onReorder: (from, to) => _reorder(pages, from, to),
                    onAdd: _addMenu,
                    onReset: () => _reset(pages.length),
                  ),
                  Expanded(child: _center(pages, selected, store)),
                  SizedBox(width: 300, child: _toolsPanel(selected)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _center(List<ManualPage> pages, ManualPage? page, PhotoStore? store) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap: the buttons go on two lines rather than overflow.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _importPhotos(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Photo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _importPdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Importer un PDF'),
                    ),
                    OutlinedButton.icon(
                      onPressed: page == null ? null : () => _crop(page),
                      icon: const Icon(Icons.crop),
                      label: const Text('Recadrer'),
                    ),
                    OutlinedButton.icon(
                      onPressed: page == null ? null : () => _duplicate(page),
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Dupliquer'),
                    ),
                    IconButton(
                      onPressed: page == null ? null : () => _delete(page),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Supprimer la page',
                    ),
                  ],
                ),
              ),
              if (page != null)
                Text(
                  'Page ${page.pageNumber} / ${pages.length}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: page == null || store == null
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Ajoutez les pages de la notice :\n'
                          'photo, photos de la galerie ou PDF.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(12),
                      child: PageCanvas(
                        // A new image (after cropping) resets the zoom.
                        key: ValueKey(page.imagePath),
                        page: page,
                        store: store,
                        strokes: _strokesOf(page),
                        onStrokesChanged: (s) => _setStrokes(page, s),
                        tool: _tool,
                        color: _color,
                        showLayer: _showLayer,
                        fingerDraws: _fingerDraws,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  int get _sprueCount =>
      ref.watch(spruesProvider(widget.kitId)).value?.length ?? 0;

  int? get _spruePlanPageId => ref
      .watch(kitsProvider)
      .value
      ?.where((k) => k.id == widget.kitId)
      .firstOrNull
      ?.spruePlanPageId;

  Widget _toolsPanel(ManualPage? page) {
    const labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);
    final canUndo = page != null && (_undo[page.id]?.isNotEmpty ?? false);
    // Material (not a coloured box) so the switches show their touch effect;
    // the panel scrolls when the screen is short.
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
                  'Annotations',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Sur un calque séparé : la notice reste intacte.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (tool, label) in [
                      (DrawTool.pen, 'Stylo'),
                      (DrawTool.highlighter, 'Surligneur'),
                      (DrawTool.eraser, 'Gomme'),
                    ])
                      PillButton(
                        label: label,
                        selected: _tool == tool,
                        onTap: () => setState(() => _tool = tool),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Couleur', style: labelStyle),
                const SizedBox(height: 8),
                Wrap(
                  children: [
                    for (final color in _penColors)
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() {
                          _color = color;
                          if (_tool == DrawTool.eraser) _tool = DrawTool.pen;
                        }),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color == _color
                                    ? AppColors.text
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: canUndo ? () => _undoLast(page) : null,
                  icon: const Icon(Icons.undo),
                  label: const Text('Annuler'),
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Grappes',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () =>
                      showSpruesDialog(context, kitId: widget.kitId),
                  icon: const Icon(Icons.view_module_outlined),
                  label: Text(
                    _sprueCount == 0
                        ? 'Déclarer les grappes'
                        : 'Grappes de la boîte ($_sprueCount)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: page != null && _spruePlanPageId == page.id,
                  onChanged: page == null
                      ? null
                      : (on) => ref
                            .read(placementRepositoryProvider)
                            .setSpruePlanPage(
                              widget.kitId,
                              on ? page.id : null,
                            ),
                  title: const Text('Plan des grappes'),
                  subtitle: const Text('Cette page montre les grappes'),
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _showLayer,
                  onChanged: (v) => setState(() => _showLayer = v),
                  title: const Text('Afficher les annotations'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _fingerDraws,
                  onChanged: (v) => setState(() => _fingerDraws = v),
                  title: const Text('Dessiner au doigt'),
                  subtitle: const Text('Sinon, le doigt sert à zoomer'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Stylet : dessiner. Deux doigts : zoomer et déplacer. '
                  'Le bout gomme du stylet efface.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 32, color: AppColors.borderLight),
                _ColourTableButton(kitId: widget.kitId),
              ],
            ),
          ),
          // The next step stays visible below the scrolling tools.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: FilledButton.icon(
              onPressed: page == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => StepsScreen(
                          kitId: widget.kitId,
                          initialPageId: page.id,
                        ),
                      ),
                    ),
              icon: const Icon(Icons.grid_view),
              label: Text(
                _steps.isEmpty
                    ? 'Découper les étapes'
                    : 'Découpage (${plural(_steps.length, 'étape')})',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page thumbnails, reordered by a long press and drag.
class _PagesColumn extends StatelessWidget {
  const _PagesColumn({
    required this.pages,
    required this.store,
    required this.selectedId,
    required this.onSelect,
    required this.onReorder,
    required this.onAdd,
    required this.onReset,
  });

  final List<ManualPage> pages;
  final PhotoStore? store;
  final int? selectedId;
  final ValueChanged<ManualPage> onSelect;
  final void Function(int from, int to) onReorder;
  final VoidCallback onAdd;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.borderLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    plural(pages.length, 'page'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                // Erasing the whole manual stays out of reach of a stray tap.
                if (pages.isNotEmpty)
                  PopupMenuButton<void>(
                    tooltip: 'Autres actions',
                    icon: const Icon(Icons.more_horiz),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        onTap: onReset,
                        child: const Text(
                          'Réinitialiser la notice',
                          style: TextStyle(color: AppColors.missingText),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (pages.length > 1)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Appui long pour déplacer',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: pages.length,
              onReorderItem: onReorder,
              itemBuilder: (context, i) {
                final page = pages[i];
                final selected = page.id == selectedId;
                final ratio = page.imageWidth > 0 && page.imageHeight > 0
                    ? page.imageWidth / page.imageHeight
                    : 210 / 297;
                return Padding(
                  key: ValueKey(page.id),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GestureDetector(
                    onTap: () => onSelect(page),
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.borderLight,
                              width: selected ? 3 : 1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: AspectRatio(
                            aspectRatio: ratio,
                            child: store == null
                                ? const ColoredBox(color: Color(0xFFEBE8E2))
                                : Image.file(
                                    store!.fileOf(page.imagePath),
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: Color(0xFFEBE8E2),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'p. ${page.pageNumber}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the manual's colour table, with how many colours it holds and how
/// many wait for a check.
class _ColourTableButton extends ConsumerWidget {
  const _ColourTableButton({required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows =
        ref.watch(colourTableRowsProvider(kitId)).value ??
        const <ColourTableRow>[];
    final waiting = rows.where((r) => r.swatchId == null).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Couleurs de la notice',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          rows.isEmpty
              ? 'Lisez le tableau des couleurs : chaque code devient une '
                    'pastille de la palette.'
              : waiting == 0
              ? '${plural(rows.length, 'couleur')}, toutes vérifiées.'
              : '${plural(rows.length, 'couleur')} · $waiting à vérifier',
          style: TextStyle(
            fontSize: 13,
            color: waiting == 0
                ? AppColors.textSecondary
                : AppColors.toCheckText,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ColourTableScreen(kitId: kitId),
            ),
          ),
          icon: const Icon(Icons.table_rows_outlined),
          label: const Text('Tableau des couleurs'),
        ),
      ],
    );
  }
}
