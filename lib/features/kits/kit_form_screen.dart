import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../manual/manual_repository.dart';
import '../manual/manual_screen.dart';
import '../variants/kit_schemes_section.dart';
import 'kit_decals_section.dart';
import 'kit_repository.dart';
import 'kit_widgets.dart';

/// Scales offered as quick choices; any other one goes through "Autre".
const _commonScales = ['1/72', '1/48', '1/35', '1/24'];

/// Value of the "+ Nouvelle marque" entry in the brand list.
const _newBrandValue = '\u0000new';

/// Folder of box photos inside the app's files folder.
const _photoFolder = 'kit_photos';

enum _PhotoChoice { camera, gallery, remove }

/// "Nouvelle maquette" (screen 1), also used to edit an existing kit.
class KitFormScreen extends ConsumerStatefulWidget {
  const KitFormScreen({super.key, this.kit});

  /// Kit being edited; null for a new one.
  final Kit? kit;

  @override
  ConsumerState<KitFormScreen> createState() => _KitFormScreenState();
}

class _KitFormScreenState extends ConsumerState<KitFormScreen> {
  /// Kit brand name; empty when not chosen.
  late String _manufacturer = widget.kit?.manufacturer ?? '';

  /// Bumped to reset the brand list when "+ Nouvelle marque" is cancelled.
  int _brandFieldRevision = 0;
  late final _reference = TextEditingController(
    text: widget.kit?.reference ?? '',
  );
  late final _name = TextEditingController(text: widget.kit?.name ?? '');
  late String _scale = widget.kit?.scale ?? '';
  late KitStatus _status = widget.kit?.status ?? KitStatus.notStarted;
  late String? _photo = widget.kit?.photoPath;
  bool _nameMissing = false;

  /// True once saved or deleted: the photo files are then up to date.
  bool _done = false;
  PhotoStore? _store;

  String? get _originalPhoto => widget.kit?.photoPath;
  bool get _isNew => widget.kit == null;

  @override
  void dispose() {
    // Leaving without saving: drop a photo taken in the meantime.
    if (!_done && _photo != _originalPhoto) _store?.delete(_photo);
    _reference.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<PhotoStore> _photoStore() async {
    final store = await ref.read(photoStoreProvider.future);
    _store = store;
    return store;
  }

  /// Photo zone tapped: camera, gallery, or remove the current photo.
  Future<void> _pickPhoto() async {
    final choice = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, _PhotoChoice.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(context, _PhotoChoice.gallery),
            ),
            if (_photo != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.missingText,
                ),
                title: const Text('Retirer la photo'),
                onTap: () => Navigator.pop(context, _PhotoChoice.remove),
              ),
          ],
        ),
      ),
    );
    switch (choice) {
      case null:
        return;
      case _PhotoChoice.remove:
        await _removePhoto();
      case _PhotoChoice.camera || _PhotoChoice.gallery:
        final store = await _photoStore();
        final path = await store.pick(
          choice == _PhotoChoice.camera
              ? ImageSource.camera
              : ImageSource.gallery,
          folder: _photoFolder,
        );
        if (path == null || !mounted) return;
        // A photo taken earlier in this session is replaced: drop it.
        if (_photo != _originalPhoto) await store.delete(_photo);
        setState(() => _photo = path);
    }
  }

  /// The original photo is only deleted when the kit is saved.
  Future<void> _removePhoto() async {
    final store = await _photoStore();
    if (_photo != _originalPhoto) await store.delete(_photo);
    if (mounted) setState(() => _photo = null);
  }

  Future<void> _chooseOtherScale() async {
    final scale = await showTextInputDialog(
      context,
      title: 'Autre échelle',
      label: 'Échelle (ex. 1/32)',
      initialValue: _commonScales.contains(_scale) ? '' : _scale,
    );
    if (scale != null) setState(() => _scale = scale);
  }

  Future<void> _save({bool openBox = false}) async {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(kitRepositoryProvider);
    final status = openBox ? KitStatus.preparing : _status;
    final kit = widget.kit;
    var kitId = kit?.id;
    if (kit == null) {
      kitId = await repo.addKit(
        name: _name.text,
        manufacturer: _manufacturer,
        reference: _reference.text,
        scale: _scale,
        status: status,
        photoPath: _photo,
      );
    } else {
      await repo.updateKit(
        kit.id,
        name: _name.text,
        manufacturer: _manufacturer,
        reference: _reference.text,
        scale: _scale,
        status: status,
        photoPath: _photo,
      );
      if (_originalPhoto != _photo) {
        await (await _photoStore()).delete(_originalPhoto);
      }
    }
    _done = true;
    if (!mounted) return;
    if (openBox) {
      // Opening the box goes straight to the manual (screen 2).
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => ManualScreen(kitId: kitId!)),
      );
      return;
    }
    Navigator.pop(context);
    messenger.showNotice('${_name.text.trim()} enregistrée');
  }

  Future<void> _delete(Kit kit) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer ${kit.name} ?',
      message:
          'La fiche, sa photo et tout ce qui y sera rattaché (notice, '
          'étapes, palette) seront supprimés.',
      confirmLabel: 'Supprimer',
    );
    if (!yes) return;
    await ref.read(kitRepositoryProvider).deleteKit(kit.id);
    final store = await _photoStore();
    _done = true;
    if (mounted) Navigator.pop(context);
    messenger.showNotice('${kit.name} supprimée');
    // Files are cleaned up once the screen is closed.
    await store.delete(_originalPhoto);
    await store.delete(_photo);
    await store.deleteFolder(manualFolder(kit.id));
  }

  @override
  Widget build(BuildContext context) {
    final kits = ref.watch(kitsProvider).value ?? const <Kit>[];
    final duplicates = findDuplicates(
      kits,
      reference: _reference.text,
      exceptId: widget.kit?.id,
    );
    final brands = ref.watch(kitBrandsProvider).value ?? const <KitBrand>[];
    final manufacturers = [for (final b in brands) b.name];

    return Scaffold(
      // The keyboard covers the bottom of the form instead of squeezing it;
      // the fields are at the top.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: _isNew ? 'Nouvelle maquette' : 'Modifier la maquette',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 400, child: _photoPanel()),
                    const SizedBox(width: 24),
                    Expanded(child: _formPanel(duplicates, manufacturers)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Material(
            color: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NuancierMetrics.radius),
              side: const BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _pickPhoto,
              child: _photo == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.photo_camera_outlined,
                          size: 40,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: NuancierMetrics.gapM),
                        Text(
                          'Photo de la boîte',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: NuancierMetrics.gapXs),
                        Text(
                          'Touchez pour prendre la photo',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    )
                  : KitPhoto(path: _photo),
            ),
          ),
        ),
        if (_photo != null) ...[
          const SizedBox(height: NuancierMetrics.gapS),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              UnderlineButton(
                label: 'Changer',
                icon: Icons.photo_camera_outlined,
                onPressed: _pickPhoto,
              ),
              const SizedBox(width: NuancierMetrics.gapL),
              UnderlineButton(
                label: 'Retirer',
                icon: Icons.delete_outline,
                destructive: true,
                onPressed: _removePhoto,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _formPanel(List<Kit> duplicates, List<String> manufacturers) {
    const labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);
    final kit = widget.kit;
    final otherScale = _scale.isNotEmpty && !_commonScales.contains(_scale);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Fields scroll if space runs short (long alert, small screen).
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (duplicates.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.toCheck,
                          borderRadius: BorderRadius.circular(
                            NuancierMetrics.radius,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.toCheckText,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                duplicateMessage(
                                  duplicates,
                                  manufacturer: _manufacturer,
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.toCheckText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _manufacturerField(manufacturers)),
                        const SizedBox(width: 20),
                        Expanded(
                          child: TextField(
                            controller: _reference,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Référence',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_nameMissing) setState(() => _nameMissing = false);
                      },
                      decoration: InputDecoration(
                        labelText: 'Nom',
                        errorText: _nameMissing
                            ? 'Le nom est nécessaire.'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Échelle', style: labelStyle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final scale in _commonScales)
                          PillButton(
                            label: scale,
                            selected: _scale == scale,
                            onTap: () => setState(
                              () => _scale = _scale == scale ? '' : scale,
                            ),
                          ),
                        if (otherScale)
                          PillButton(
                            label: _scale,
                            selected: true,
                            onTap: _chooseOtherScale,
                          ),
                        UnderlineButton(
                          label: 'Autre',
                          icon: Icons.add,
                          onPressed: _chooseOtherScale,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (kit == null)
                      Row(
                        children: [
                          const Text('Statut', style: labelStyle),
                          const SizedBox(width: 10),
                          const KitStatusChip(
                            KitStatus.notStarted,
                            label: 'Pas commencée · en réserve',
                          ),
                        ],
                      )
                    else
                      FilterGroup(
                        title: 'Statut',
                        child: FilterTabs<KitStatus>(
                          options: [
                            for (final status in KitStatus.values)
                              FilterOption(status, status.label),
                          ],
                          selected: _status,
                          onSelected: (s) => setState(() => _status = s),
                        ),
                      ),
                    if (kit != null) ...[
                      const SizedBox(height: 28),
                      KitSchemesSection(kitId: kit.id),
                      const SizedBox(height: 28),
                      KitDecalsSection(kitId: kit.id),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (kit != null)
                  UnderlineButton(
                    label: 'Supprimer',
                    destructive: true,
                    onPressed: () => _delete(kit),
                  ),
                const Spacer(),
                if (kit == null) ...[
                  // Flexible: the labels shorten with "…" rather than
                  // overflow on a narrow screen.
                  Flexible(
                    child: UnderlineButton(
                      label: 'Enregistrer',
                      onPressed: _save,
                    ),
                  ),
                  const SizedBox(width: NuancierMetrics.gapL),
                  Flexible(
                    child: SwatchButton(
                      label: 'Enregistrer et ouvrir la boîte',
                      onPressed: () => _save(openBox: true),
                    ),
                  ),
                ] else
                  SwatchButton(label: 'Enregistrer', onPressed: _save),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Kit brand list, with "+ Nouvelle marque" at the bottom.
  Widget _manufacturerField(List<String> manufacturers) {
    // A kit saved with a brand that has since been deleted keeps its name.
    final options = [
      ...manufacturers,
      if (_manufacturer.isNotEmpty && !manufacturers.contains(_manufacturer))
        _manufacturer,
    ];
    return DropdownButtonFormField<String>(
      // A new key refreshes the field after a brand is added.
      key: ValueKey((_manufacturer, options.length, _brandFieldRevision)),
      initialValue: _manufacturer.isEmpty ? null : _manufacturer,
      isExpanded: true,
      hint: const Text('Choisir'),
      decoration: const InputDecoration(labelText: 'Marque'),
      items: [
        for (final name in options)
          DropdownMenuItem(value: name, child: Text(name)),
        const DropdownMenuItem(
          value: _newBrandValue,
          child: Text(
            '+ Nouvelle marque',
            style: TextStyle(color: AppColors.accent),
          ),
        ),
      ],
      onChanged: (value) async {
        if (value != _newBrandValue) {
          setState(() => _manufacturer = value ?? '');
          return;
        }
        final name = await showTextInputDialog(
          context,
          title: 'Nouvelle marque',
          label: 'Nom de la marque',
          confirmLabel: 'Ajouter',
        );
        if (name == null) {
          // Back to the previous choice instead of "+ Nouvelle marque".
          setState(() => _brandFieldRevision++);
          return;
        }
        final saved = await ref.read(kitRepositoryProvider).addKitBrand(name);
        if (mounted) setState(() => _manufacturer = saved);
      },
    );
  }
}
