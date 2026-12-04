import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart'
    show ColourTableRow, Kit, ManualPage, PaletteSwatch;
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swatch_dot.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../catalog/catalog_repository.dart';
import '../kits/kit_repository.dart';
import '../manual/kit_header.dart';
import '../manual/manual_repository.dart';
import '../palette/palette_repository.dart';
import '../steps/zone_editor.dart' show DashedRectPainter;
import 'colour_table.dart';
import 'colour_table_reading.dart';
import 'colour_table_repository.dart';
import 'marker_reader.dart';
import 'step_reading_dialogs.dart';

/// The manual's colour table (brick 7b): read on the page, checked by Eric,
/// each row then a palette swatch. Left, the table on its page; right, its
/// rows.
class ColourTableScreen extends ConsumerStatefulWidget {
  const ColourTableScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<ColourTableScreen> createState() => _ColourTableScreenState();
}

class _ColourTableScreenState extends ConsumerState<ColourTableScreen> {
  int? _selectedRowId;
  Kit? _kit;

  /// The manual's format chosen for the last reading, if Eric changed it.
  ColourCodeProfile? _chosenProfile;

  /// The manual's format: chosen by Eric, or the kit maker's.
  ColourCodeProfile get _profile =>
      _chosenProfile ??
      ColourCodeProfile.forManufacturer(_kit?.manufacturer ?? '');

  String get _codeHint => _profile.style == CodeStyle.writtenCodes
      ? 'Code de la notice (ex. XF-16)'
      : 'Code de la notice (ex. 28 ou C28)';

  ColourTableRepository get _repo => ref.read(colourTableRepositoryProvider);

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  /// Asks for the page of the table and the manual's format, then reads.
  Future<void> _read(List<ManualPage> pages, int? currentPageId) async {
    final store = await ref.read(photoStoreProvider.future);
    if (!mounted) return;
    final choice = await showDialog<_TableChoice>(
      context: context,
      builder: (_) => _TablePageDialog(
        pages: pages,
        store: store,
        initialPageId: currentPageId,
        initialProfile: _profile,
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _chosenProfile = choice.profile);
    final service = await ref.read(colourTableReadingServiceProvider.future);
    if (!mounted) return;
    final result = await runReading(
      context,
      title: 'Lecture du tableau des couleurs',
      pageCount: choice.pages.length,
      fallback: 'Les couleurs peuvent être ajoutées à la main.',
      // Wrapped: a reading that found no table is not a failed one.
      read: (reader, onProgress, isCancelled) async => (
        table: await service.read(
          widget.kitId,
          choice.pages,
          reader: reader,
          profile: choice.profile,
          onProgress: onProgress,
          isCancelled: isCancelled,
        ),
      ),
    );
    if (!mounted || result == null) return;
    await _showSummary(result.table, choice);
  }

  Future<void> _showSummary(ColourTableResult? result, _TableChoice choice) {
    final missing = result == null
        ? const <String>[]
        : [
            for (final i in result.gapsAfter)
              result.rows[i].code.isEmpty
                  ? 'après la ligne ${i + 1}'
                  : 'après ${result.rows[i].code}',
          ];
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          result == null
              ? choice.pages.length == 1
                    ? 'Aucun code lu sur la page ${choice.pages.single.pageNumber}'
                    : 'Aucun tableau des couleurs trouvé'
              : '${plural(result.rows.length, 'couleur')} '
                    'sur la page ${result.page.pageNumber}',
        ),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result == null)
                Text(
                  choice.profile.style == CodeStyle.writtenCodes
                      ? 'La lecture cherche des codes Tamiya écrits en '
                            'clair (X-1, XF-16, TS-100…) et n’en a pas lu. '
                            'Vérifiez la page et le format, ou ajoutez les '
                            'couleurs à la main.'
                      : 'La lecture cherche une colonne de petites cases '
                            'noires numérotées, comme chez Platz / NuNu, et '
                            'n’en a pas vu. Vérifiez la page et le format, '
                            'ou ajoutez les couleurs à la main.',
                )
              else ...[
                Text(
                  result.proposed == 0
                      ? 'Toutes ces couleurs étaient déjà vérifiées : leur '
                            'place sur la page est mise à jour.'
                      : '${result.proposed == 1 ? '1 couleur' : '${result.proposed} couleurs'} '
                            'à vérifier : contrôlez chaque code avec la '
                            'notice, puis validez le tableau.',
                ),
                if (result.unread > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${result.unread == 1 ? '1 code non lu' : '${result.unread} codes non lus'} : '
                    'touchez la ligne pour le saisir.',
                    style: const TextStyle(color: AppColors.toCheckText),
                  ),
                ],
                if (missing.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Une ligne semble manquer ${missing.join(', ')} : '
                    'ajoutez-la à la main.',
                    style: const TextStyle(color: AppColors.toCheckText),
                  ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _editCode(ColourTableRow row) async {
    final text = await showTextInputDialog(
      context,
      title: row.code.isEmpty ? 'Saisir le code' : 'Corriger le code',
      label: _codeHint,
      initialValue: row.code,
    );
    if (text == null) return;
    await _repo.setCode(row, ColourTableRepository.normalise(text, _profile));
  }

  Future<void> _add() async {
    final text = await showTextInputDialog(
      context,
      title: 'Ajouter une couleur',
      label: _codeHint,
      confirmLabel: 'Ajouter à la palette',
    );
    if (text == null) return;
    await _repo.addRow(
      widget.kitId,
      ColourTableRepository.normalise(text, _profile),
      _profile,
    );
    _snack('Couleur ajoutée au tableau et à la palette.');
  }

  Future<void> _remove(ColourTableRow row) async {
    await _repo.remove(row);
    if (_selectedRowId == row.id) setState(() => _selectedRowId = null);
    _snack(
      row.swatchId == null
          ? 'Ligne retirée du tableau.'
          : 'Ligne retirée du tableau. Sa pastille reste dans la palette.',
      action: SnackBarAction(
        label: 'Annuler',
        onPressed: () => _repo.restore(row),
      ),
    );
  }

  Future<void> _validate({ColourTableRow? row}) async {
    final added = await _repo.validate(widget.kitId, _profile, rowId: row?.id);
    if (!mounted) return;
    _snack(
      added == 0
          ? 'Couleur reliée à la pastille du même code.'
          : added == 1
          ? '1 couleur ajoutée à la palette.'
          : '$added couleurs ajoutées à la palette.',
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
    final rows =
        ref.watch(colourTableRowsProvider(widget.kitId)).value ??
        const <ColourTableRow>[];
    final swatches =
        ref.watch(swatchesProvider(widget.kitId)).value ??
        const <PaletteSwatch>[];
    final catalog = ref.watch(catalogProvider).value ?? const <CatalogEntry>[];
    final store = ref.watch(photoStoreProvider).value;
    if (kit == null) return const Scaffold();
    _kit = kit;

    final pageId = rows.map((r) => r.pageId).nonNulls.firstOrNull;
    final page = pages.where((p) => p.id == pageId).firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: '2 Notice · couleurs'),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: page != null && store != null
                        ? _TableView(
                            page: page,
                            store: store,
                            rows: [
                              for (final r in rows)
                                if (r.pageId == page.id && r.top != null) r,
                            ],
                            selectedRowId: _selectedRowId,
                            onSelect: (id) =>
                                setState(() => _selectedRowId = id),
                          )
                        : _emptyView(kit, pages, rows),
                  ),
                  _rowsPanel(pages, rows, swatches, catalog),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyView(
    Kit kit,
    List<ManualPage> pages,
    List<ColourTableRow> rows,
  ) {
    final canRead = MlKitTextReader.isAvailable && pages.isNotEmpty;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.table_rows_outlined,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              rows.isEmpty
                  ? 'Tableau des couleurs de la notice'
                  : 'Couleurs saisies à la main',
              style: const TextStyle(
                fontFamily: AppFonts.title,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              pages.isEmpty
                  ? 'Importez d’abord les pages de la notice. Les couleurs '
                        'peuvent aussi être ajoutées à la main.'
                  : canRead
                  ? 'Choisissez la page du tableau des couleurs : la '
                        'tablette lit ses codes, à vérifier. Une fois '
                        'validé, chaque code devient une pastille de la '
                        'palette et sert de repère pour lire les codes '
                        'près des pièces.'
                  : 'La lecture automatique n’existe que sur la tablette '
                        'Android. Ajoutez les couleurs à la main.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (canRead) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _read(pages, null),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Lire le tableau des couleurs'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _rowsPanel(
    List<ManualPage> pages,
    List<ColourTableRow> rows,
    List<PaletteSwatch> swatches,
    List<CatalogEntry> catalog,
  ) {
    final waiting = rows.where((r) => r.swatchId == null).toList();
    final ready = waiting.where((r) => r.code.isNotEmpty).length;
    final canRead = MlKitTextReader.isAvailable && pages.isNotEmpty;
    final swatchById = {for (final s in swatches) s.id: s};

    return Container(
      width: 420,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.borderLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tableau des couleurs',
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rows.isEmpty
                      ? 'Aucune couleur pour l’instant.'
                      : waiting.isEmpty
                      ? '${plural(rows.length, 'couleur')}, toutes vérifiées.'
                      : '${plural(rows.length, 'couleur')} · '
                            '${waiting.length} à vérifier',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          Expanded(
            child: rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Les couleurs lues sur la notice ou ajoutées à la main '
                      'apparaissent ici.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AppColors.borderLight),
                    itemBuilder: (context, i) {
                      final row = rows[i];
                      return _RowTile(
                        row: row,
                        paint: _paintOf(row.code, catalog),
                        swatch: swatchById[row.swatchId],
                        selected: row.id == _selectedRowId,
                        onTap: () => setState(
                          () => _selectedRowId = row.id == _selectedRowId
                              ? null
                              : row.id,
                        ),
                        onEdit: row.swatchId == null
                            ? () => _editCode(row)
                            : null,
                        onValidate: row.swatchId == null && row.code.isNotEmpty
                            ? () => _validate(row: row)
                            : null,
                        onRemove: () => _remove(row),
                      );
                    },
                  ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (ready > 0) ...[
                  FilledButton.icon(
                    onPressed: () => _validate(),
                    icon: const Icon(Icons.check),
                    label: Text(
                      ready == waiting.length
                          ? 'Valider le tableau'
                          : 'Valider ${plural(ready, 'couleur')} lue${ready > 1 ? 's' : ''}',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _add,
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter'),
                      ),
                    ),
                    if (canRead && rows.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _read(
                            pages,
                            rows.map((r) => r.pageId).nonNulls.firstOrNull,
                          ),
                          icon: const Icon(Icons.document_scanner_outlined),
                          label: const Text('Relire'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The catalogue paint of a code, in the profile's brand first.
  CatalogEntry? _paintOf(String code, List<CatalogEntry> catalog) {
    if (code.isEmpty) return null;
    final found = catalog.where(
      (e) => e.paint.code.toUpperCase() == code.toUpperCase(),
    );
    return found
            .where((e) => e.brand.name == _profile.paintBrand)
            .firstOrNull ??
        found.firstOrNull;
  }
}

/// A row of the table: code printed, catalogue paint, other ranges, and
/// whether it is checked (its palette swatch) or waiting.
class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.row,
    required this.paint,
    required this.swatch,
    required this.selected,
    required this.onTap,
    required this.onEdit,
    required this.onValidate,
    required this.onRemove,
  });

  final ColourTableRow row;
  final CatalogEntry? paint;
  final PaletteSwatch? swatch;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onValidate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final unread = row.code.isEmpty;
    final paint = this.paint;
    final title = unread
        ? 'Code non lu'
        : paint == null
        ? '${row.code} · hors catalogue'
        : '${paint.label} · ${paint.paint.name}';
    return Material(
      color: selected ? AppColors.background : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
          child: Row(
            children: [
              _CodeBadge(code: row.code),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: unread ? AppColors.toCheckText : AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (swatch != null)
                          'Pastille ${swatch!.number}'
                        else
                          'À vérifier',
                        if (row.pageId == null) 'ajoutée à la main',
                        if (row.otherCodes case final o?) 'aussi $o',
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 13,
                        color: swatch == null
                            ? AppColors.toCheckText
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (swatch != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SwatchDot(
                    number: swatch!.number,
                    color: paint?.paint.color,
                    size: 28,
                  ),
                )
              else if (onValidate != null)
                IconButton(
                  onPressed: onValidate,
                  icon: const Icon(Icons.check),
                  tooltip: 'Valider cette couleur',
                ),
              PopupMenuButton<VoidCallback>(
                tooltip: 'Plus d’actions',
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  if (onEdit != null)
                    PopupMenuItem(
                      value: onEdit,
                      child: Text(
                        unread ? 'Saisir le code' : 'Corriger le code',
                      ),
                    ),
                  PopupMenuItem(
                    value: onRemove,
                    child: const Text('Retirer du tableau'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The code as the manual prints it: white number in a black box.
class _CodeBadge extends StatelessWidget {
  const _CodeBadge({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final number = RegExp(r'[0-9]+$').firstMatch(code)?.group(0);
    return Container(
      constraints: const BoxConstraints(minWidth: 40),
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: code.isEmpty ? AppColors.toCheck : AppColors.text,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        code.isEmpty ? '?' : number ?? code,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: code.isEmpty ? AppColors.toCheckText : Colors.white,
        ),
      ),
    );
  }
}

/// The table on its page, zoomed on its rows: a row waiting for a check in
/// dashed orange, a checked one in grey, the selected one filled.
class _TableView extends StatelessWidget {
  const _TableView({
    required this.page,
    required this.store,
    required this.rows,
    required this.selectedRowId,
    required this.onSelect,
  });

  final ManualPage page;
  final PhotoStore store;
  final List<ColourTableRow> rows;
  final int? selectedRowId;
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    final pw = page.imageWidth.toDouble(), ph = page.imageHeight.toDouble();
    if (pw == 0 || ph == 0 || rows.isEmpty) return const SizedBox();
    // The table's area: its rows, with a margin, up to the page's right.
    final h = rows.map((r) => r.height!).reduce(math.max);
    final top = math.max(0.0, rows.map((r) => r.top!).reduce(math.min) - h);
    final bottom = math.min(
      1.0,
      rows.map((r) => r.top! + r.height!).reduce(math.max) + h,
    );
    final left = math.max(
      0.0,
      rows.map((r) => r.left!).reduce(math.min) - h * ph / pw * 2,
    );
    final area = Rect.fromLTRB(left, top, 1, bottom);

    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Page ${page.pageNumber} · deux doigts pour zoomer',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final aw = area.width * pw, ah = area.height * ph;
                final scale = math.min(
                  constraints.maxWidth / aw,
                  constraints.maxHeight / ah,
                );
                final w = pw * scale, hp = ph * scale;
                return InteractiveViewer(
                  maxScale: 4,
                  child: Center(
                    child: SizedBox(
                      width: aw * scale,
                      height: ah * scale,
                      child: ClipRect(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: -area.left * w,
                              top: -area.top * hp,
                              width: w,
                              height: hp,
                              child: Image.file(
                                store.fileOf(page.imagePath),
                                fit: BoxFit.fill,
                              ),
                            ),
                            for (final r in rows) _rowMark(r, area, w, hp),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The row of [r] on the page: from just left of its box to the table's
  /// right edge.
  Widget _rowMark(ColourTableRow r, Rect area, double w, double h) {
    final selected = r.id == selectedRowId;
    final pad = r.height! * 0.25;
    // Up to the next column of the table, if any, else the page's edge.
    final nextColumn = rows
        .map((o) => o.left!)
        .where((l) => l > r.left! + 0.08)
        .fold(area.right, math.min);
    final rect = Rect.fromLTRB(
      (r.left! - pad * h / w - area.left) * w,
      (r.top! - pad - area.top) * h,
      (nextColumn - area.left) * w - 8,
      (r.top! + r.height! + pad - area.top) * h,
    );
    final waiting = r.swatchId == null;
    return Positioned.fromRect(
      rect: rect,
      child: GestureDetector(
        onTap: () => onSelect(selected ? null : r.id),
        child: waiting
            ? CustomPaint(
                painter: DashedRectPainter(
                  color: AppColors.accent,
                  width: selected ? 3 : 1.5,
                  fill: AppColors.accent.withValues(
                    alpha: selected ? 0.14 : 0.03,
                  ),
                ),
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.accent.withValues(alpha: 0.14)
                      : null,
                  border: Border.all(
                    color: selected
                        ? AppColors.accent
                        : AppColors.textSecondary,
                    width: selected ? 3 : 1,
                  ),
                ),
              ),
      ),
    );
  }
}

/// The page of the colour table and the manual's format, as Eric chose
/// them: one page, or every page when the table is looked for.
typedef _TableChoice = ({List<ManualPage> pages, ColourCodeProfile profile});

/// Asks for the page holding the colour table, among the manual's pages,
/// and the manual's format.
class _TablePageDialog extends StatefulWidget {
  const _TablePageDialog({
    required this.pages,
    required this.store,
    required this.initialPageId,
    required this.initialProfile,
  });

  final List<ManualPage> pages;
  final PhotoStore store;
  final int? initialPageId;
  final ColourCodeProfile initialProfile;

  @override
  State<_TablePageDialog> createState() => _TablePageDialogState();
}

class _TablePageDialogState extends State<_TablePageDialog> {
  late int? _pageId = widget.initialPageId;
  late ColourCodeProfile _profile = widget.initialProfile;

  @override
  Widget build(BuildContext context) {
    final page = widget.pages.where((p) => p.id == _pageId).firstOrNull;
    return AlertDialog(
      title: const Text('Page du tableau des couleurs'),
      content: SizedBox(
        width: 880,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Format de la notice'),
                const SizedBox(width: 16),
                for (final p in ColourCodeProfile.all) ...[
                  PillButton(
                    label: p.name,
                    selected: p == _profile,
                    onTap: () => setState(() => _profile = p),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _profile.style == CodeStyle.writtenCodes
                  ? 'Codes écrits en clair (X-1, XF-16, TS-100), en général '
                        'sous « Paints required » en page 1.'
                  : 'Petites cases noires numérotées (Mr. Color), en général '
                        'en page 2.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 140,
                  childAspectRatio: 0.62,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: widget.pages.length,
                itemBuilder: (context, i) {
                  final p = widget.pages[i];
                  final selected = p.id == _pageId;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: 'Page ${p.pageNumber}',
                    child: InkWell(
                      onTap: () => setState(() => _pageId = p.id),
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.accent
                                      : AppColors.borderLight,
                                  width: selected ? 3 : 1,
                                ),
                              ),
                              padding: const EdgeInsets.all(4),
                              child: Image.file(
                                widget.store.fileOf(p.imagePath),
                                cacheWidth: 240,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const SizedBox(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'p. ${p.pageNumber}',
                            style: TextStyle(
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        // Platz tables are found on their own; Tamiya codes are on many
        // pages, so the table page must be chosen.
        if (_profile.style == CodeStyle.boxedNumbers)
          OutlinedButton(
            onPressed: () => Navigator.pop(context, (
              pages: widget.pages,
              profile: _profile,
            )),
            child: const Text('Chercher dans toute la notice'),
          ),
        FilledButton(
          onPressed: page == null
              ? null
              : () =>
                    Navigator.pop(context, (pages: [page], profile: _profile)),
          child: Text(
            page == null ? 'Lire la page' : 'Lire la page ${page.pageNumber}',
          ),
        ),
      ],
    );
  }
}
