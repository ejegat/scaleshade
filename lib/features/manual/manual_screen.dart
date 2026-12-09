import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../kits/preparation.dart';
import '../../core/database/app_database.dart' show ManualPage;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../kits/kit_repository.dart';
import 'annotations.dart';
import 'crop_screen.dart';
import 'kit_header.dart';
import 'manual_repository.dart';
import 'page_canvas.dart';
import 'page_import.dart';
import '../steps/step_repository.dart';

/// Kit manual (screen 2): pages on the left, the selected page in large
/// with Eric's notes (read only: they are written on each step since lot 4).
class ManualScreen extends ConsumerStatefulWidget {
  const ManualScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends ConsumerState<ManualScreen> {
  int? _selectedId;

  ManualRepository get _repo => ref.read(manualRepositoryProvider);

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
      messenger.showNotice(message);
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
          '${pageCount > 1 ? 'leurs' : 'ses'} notes seront supprimées'
          '${_steps.isEmpty ? '' : ', ainsi que le découpage des étapes'}. '
          'Vous pourrez réimporter la notice ensuite.',
      confirmLabel: 'Réinitialiser',
    );
    if (!yes || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final store = await ref.read(photoStoreProvider.future);
    await _repo.deleteAllPages(widget.kitId);
    if (mounted) setState(() => _selectedId = null);
    messenger.showNotice('Notice réinitialisée');
    await store.deleteFolder(manualFolder(widget.kitId));
  }

  Future<void> _delete(ManualPage page) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer la page ${page.pageNumber} ?',
      message: _zonesOn(page.id) > 0
          ? 'La page, ses notes et ses zones d’étapes seront supprimées.'
          : 'La page et ses notes seront supprimées.',
      confirmLabel: 'Supprimer',
    );
    if (!yes) return;
    final store = await ref.read(photoStoreProvider.future);
    await _repo.deletePage(page);
    await store.delete(page.imagePath);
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
    // Kept up to date for the reset of the manual (it clears the steps).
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
                    UnderlineButton(
                      label: 'Photo',
                      icon: Icons.photo_camera_outlined,
                      onPressed: () => _importPhotos(ImageSource.camera),
                    ),
                    UnderlineButton(
                      label: 'Importer un PDF',
                      icon: Icons.picture_as_pdf_outlined,
                      onPressed: _importPdf,
                    ),
                    UnderlineButton(
                      label: 'Recadrer',
                      icon: Icons.crop,
                      onPressed: page == null ? null : () => _crop(page),
                    ),
                    UnderlineButton(
                      label: 'Dupliquer',
                      icon: Icons.copy_outlined,
                      onPressed: page == null ? null : () => _duplicate(page),
                    ),
                    UnderlineButton(
                      label: 'Supprimer',
                      icon: Icons.delete_outline,
                      onPressed: page == null ? null : () => _delete(page),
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
                        strokes: decodeStrokes(page.annotations),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Les notes se prennent maintenant sur chaque étape, dans '
                  'l’onglet Pastilles et à l’établi.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              SwatchButton(
                label: 'Suivant : Couleurs',
                icon: Icons.arrow_forward,
                onPressed: () =>
                    openKitTab(context, widget.kitId, PrepStep.colours),
              ),
            ],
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
                                  ? AppColors.text
                                  : AppColors.borderLight,
                              width: selected ? 3 : 1,
                            ),
                            borderRadius: BorderRadius.circular(
                              NuancierMetrics.radius,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: AspectRatio(
                            aspectRatio: ratio,
                            child: store == null
                                ? const ColoredBox(color: AppColors.background)
                                : Image.file(
                                    store!.fileOf(page.imagePath),
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: AppColors.background,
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
                UnderlineButton(
                  label: 'Ajouter',
                  icon: Icons.add,
                  onPressed: onAdd,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
