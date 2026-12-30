import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';

import '../../core/database/app_database.dart' show Part, PartNumbering, Sprue;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../kits/kit_repository.dart';
import '../kits/preparation.dart';
import '../manual/kit_header.dart';
import 'parts_repository.dart';

/// Preparation tab "Pièces" (brick 7c): the parts of the box, declared per
/// sprue (name, number of parts, copies: A1 to A30 are created) or as plain
/// numbers (1 to N, Revell). Parts can be added, marked unused or removed.
class PartsScreen extends ConsumerStatefulWidget {
  const PartsScreen({super.key, required this.kitId});

  final int kitId;

  @override
  ConsumerState<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends ConsumerState<PartsScreen> {
  /// Sprue whose parts are shown; null for all the parts.
  int? _selectedId;

  PartsRepository get _repo => ref.read(partsRepositoryProvider);

  void _snack(String text, {VoidCallback? onUndo}) =>
      ScaffoldMessenger.of(context).showNotice(text, onUndo: onUndo);

  /// Declares a sprue; false when its name is taken.
  Future<bool> _addSprue(String name, int count, int copies) async {
    try {
      final id = await _repo.addSprue(
        widget.kitId,
        name,
        count,
        copies: copies,
      );
      if (mounted) setState(() => _selectedId = id);
      return true;
    } on DuplicateSprueException {
      _snack('${sprueTitle(normalizeSprueName(name))} est déjà déclarée.');
      return false;
    }
  }

  Future<void> _editSprue(Sprue sprue, List<Sprue> sprues) async {
    final value = await showDialog<_SprueValue>(
      context: context,
      builder: (_) => _SprueDialog(sprue: sprue),
    );
    if (value == null) return;
    try {
      await _repo.updateSprue(
        sprue,
        value.name,
        value.count,
        copies: value.copies,
      );
    } on DuplicateSprueException {
      _snack(
        '${sprueTitle(normalizeSprueName(value.name))} est déjà déclarée.',
      );
    }
  }

  Future<void> _deleteSprue(Sprue sprue) async {
    final placed = await _repo.placementCountOnSprue(sprue.id);
    if (!mounted) return;
    if (placed > 0) {
      final yes = await showConfirmDialog(
        context,
        title: 'Supprimer ${sprueTitle(sprue.name)} ?',
        message:
            'Ses pièces portent ${plural(placed, 'couleur posée')} sur la '
            'notice : elles seront retirées aussi.',
        confirmLabel: 'Supprimer',
      );
      if (!yes) return;
    }
    await _repo.deleteSprue(sprue);
    if (!mounted) return;
    if (_selectedId == sprue.id) setState(() => _selectedId = null);
    _snack(
      '${sprueTitle(sprue.name)} supprimée.',
      onUndo: placed > 0
          ? null
          : () => _undo(
              () => _repo.addSprue(
                widget.kitId,
                sprue.name,
                sprue.partCount,
                copies: sprue.copies,
              ),
            ),
    );
  }

  /// « Annuler » a removal, with a message when the sprue or the part was
  /// declared again meanwhile.
  Future<void> _undo(Future<int> Function() restore) async {
    try {
      await restore();
    } on DuplicateSprueException {
      if (mounted) _snack('Cette grappe est déjà déclarée.');
    } on DuplicatePartException catch (e) {
      if (mounted) _snack('La pièce ${e.label} existe déjà.');
    }
  }

  Future<void> _setPlainCount(int count) async {
    await _repo.setPlainCount(widget.kitId, count);
    _snack('Pièces 1 à $count déclarées.');
  }

  Future<void> _setNumbering(PartNumbering numbering) =>
      _repo.setNumbering(widget.kitId, numbering);

  Future<void> _addPart(Sprue? sprue) async {
    final text = await showTextInputDialog(
      context,
      title: sprue == null
          ? 'Ajouter une pièce'
          : 'Ajouter une pièce sur ${sprueTitle(sprue.name)}',
      label: 'Numéro',
      confirmLabel: 'Ajouter',
      digitsOnly: true,
    );
    final number = int.tryParse(text ?? '');
    if (number == null || number < 1) return;
    try {
      await _repo.addPart(widget.kitId, sprueId: sprue?.id, number: number);
    } on DuplicatePartException catch (e) {
      _snack('La pièce ${e.label} existe déjà.');
    }
  }

  Future<void> _tapPart(Part part) async {
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Pièce ${part.reference}'),
        children: [
          for (final (value, icon, label) in [
            part.isUnused
                ? ('used', Icons.check_circle_outline, 'Marquer utilisée')
                : ('unused', Icons.block, 'Marquer inutilisée'),
            ('delete', Icons.delete_outline, 'Retirer la pièce'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, value),
              child: SizedBox(
                height: kMinTouchTarget,
                child: Row(
                  children: [
                    Icon(icon),
                    const SizedBox(width: 16),
                    Text(label, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'used' || 'unused':
        await _repo.setUnused(part.id, action == 'unused');
      case 'delete':
        final placed = await _repo.placementCount([part.id]);
        if (!mounted) return;
        if (placed > 0) {
          final yes = await showConfirmDialog(
            context,
            title: 'Retirer ${part.reference} ?',
            message:
                'Elle porte ${plural(placed, 'couleur posée')} sur la '
                'notice : ${placed > 1 ? 'elles seront retirées' : 'elle sera retirée'} aussi.',
            confirmLabel: 'Retirer',
          );
          if (!yes) return;
        }
        await _repo.deletePart(part.id);
        if (!mounted) return;
        _snack(
          'Pièce ${part.reference} retirée.',
          onUndo: placed > 0
              ? null
              : () => _undo(
                  () => _repo.addPart(
                    widget.kitId,
                    sprueId: part.sprueId,
                    number: part.number,
                  ),
                ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kit = ref
        .watch(kitsProvider)
        .value
        ?.where((k) => k.id == widget.kitId)
        .firstOrNull;
    final sprues =
        ref.watch(spruesProvider(widget.kitId)).value ?? const <Sprue>[];
    final parts =
        ref.watch(partsProvider(widget.kitId)).value ?? const <Part>[];
    if (kit == null) return const Scaffold();

    final plain = kit.partNumbering == PartNumbering.plain;
    final selected = sprues.where((s) => s.id == _selectedId).firstOrNull;
    final shown = selected == null
        ? parts
        : [
            for (final p in parts)
              if (p.sprueId == selected.id) p,
          ];
    final unused = parts.where((p) => p.isUnused).length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            KitHeader(kit: kit, current: PrepStep.sprues),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Pièces de la boîte',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                              ),
                              FilterTabs<PartNumbering>(
                                options: const [
                                  FilterOption(
                                    PartNumbering.bySprue,
                                    'Par grappe',
                                  ),
                                  FilterOption(
                                    PartNumbering.plain,
                                    'Numéro simple',
                                  ),
                                ],
                                selected: kit.partNumbering,
                                onSelected: _setNumbering,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            [
                              plural(parts.length, 'pièce'),
                              if (sprues.isNotEmpty)
                                plural(sprues.length, 'grappe'),
                              if (unused > 0)
                                '$unused inutilisée${unused > 1 ? 's' : ''}',
                            ].join(' · '),
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            plain
                                ? 'Numéro simple (Revell…) : les pièces sont '
                                      'numérotées 1, 2, 3… dans toute la boîte. '
                                      'Les grappes sont facultatives.'
                                : 'Par grappe : la lettre imprimée sur la '
                                      'grappe (A, B, PE…) ou un nom, et son '
                                      'nombre de pièces. Les pièces A1, A2… '
                                      'sont créées d’office.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (plain) ...[
                            _PlainCountForm(
                              key: ValueKey(parts.length),
                              current: parts
                                  .where((p) => p.sprueId == null)
                                  .fold(
                                    0,
                                    (m, p) => p.number > m ? p.number : m,
                                  ),
                              onApply: _setPlainCount,
                            ),
                            const SizedBox(height: 16),
                          ],
                          _AddSprueForm(
                            sprues: sprues,
                            optional: plain,
                            onAdd: _addSprue,
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: _SprueList(
                              sprues: sprues,
                              parts: parts,
                              selectedId: _selectedId,
                              onSelect: (id) => setState(
                                () =>
                                    _selectedId = id == _selectedId ? null : id,
                              ),
                              onEdit: (s) => _editSprue(s, sprues),
                              onDelete: _deleteSprue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    child: _PartsPanel(
                      title: selected == null
                          ? 'Toutes les pièces'
                          : sprueTitle(selected.name),
                      parts: shown,
                      onPart: _tapPart,
                      onAdd: () => _addPart(selected),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _SprueValue = ({String name, int count, int copies});

final _digits = [FilteringTextInputFormatter.digitsOnly];

/// One line to declare a sprue: name (next letter proposed), number of
/// parts (kept from the last one), copies, "Ajouter la grappe".
class _AddSprueForm extends StatefulWidget {
  const _AddSprueForm({
    required this.sprues,
    required this.optional,
    required this.onAdd,
  });

  final List<Sprue> sprues;

  /// Plain numbers: sprues are only names, their parts are not created.
  final bool optional;
  final Future<bool> Function(String name, int count, int copies) onAdd;

  @override
  State<_AddSprueForm> createState() => _AddSprueFormState();
}

class _AddSprueFormState extends State<_AddSprueForm> {
  late final _name = TextEditingController(
    text: nextSprueLetter(widget.sprues),
  );
  final _count = TextEditingController();
  final _copies = TextEditingController(text: '1');

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _copies.dispose();
    super.dispose();
  }

  _SprueValue? get _value {
    final name = normalizeSprueName(_name.text);
    final count = int.tryParse(_count.text.trim());
    final copies = int.tryParse(_copies.text.trim());
    if (name.isEmpty || name.length > 40) return null;
    if (count == null || count < 1 || count > 999) return null;
    if (copies == null || copies < 1 || copies > 20) return null;
    return (name: name, count: count, copies: copies);
  }

  Future<void> _submit() async {
    if (_value case final v?) {
      if (!await widget.onAdd(v.name, v.count, v.copies)) return;
      // Ready for the next sprue: the next letter, same number of parts.
      final name = v.name;
      final next = name.length == 1 && name.compareTo('Z') < 0
          ? String.fromCharCode(name.codeUnitAt(0) + 1)
          : '';
      setState(() {
        _name.text = isLetterSprue(name) ? next : '';
        _copies.text = '1';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: widget.optional
                  ? 'Grappe (facultatif)'
                  : 'Lettre ou nom de la grappe',
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 100,
          child: TextField(
            controller: _count,
            keyboardType: TextInputType.number,
            inputFormatters: _digits,
            decoration: const InputDecoration(labelText: 'Pièces'),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 120,
          child: TextField(
            controller: _copies,
            keyboardType: TextInputType.number,
            inputFormatters: _digits,
            decoration: const InputDecoration(labelText: 'Exemplaires'),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: 16),
        // Plain numbers: the count is the main action, sprues are optional.
        if (widget.optional)
          UnderlineButton(
            onPressed: _value == null ? null : _submit,
            icon: Icons.add,
            label: 'Ajouter',
          )
        else
          SwatchButton(
            onPressed: _value == null ? null : _submit,
            icon: Icons.add,
            label: 'Ajouter',
          ),
      ],
    );
  }
}

/// Plain numbers: how many parts the box has.
class _PlainCountForm extends StatefulWidget {
  const _PlainCountForm({
    super.key,
    required this.current,
    required this.onApply,
  });

  final int current;
  final ValueChanged<int> onApply;

  @override
  State<_PlainCountForm> createState() => _PlainCountFormState();
}

class _PlainCountFormState extends State<_PlainCountForm> {
  late final _count = TextEditingController(
    text: widget.current == 0 ? '' : '${widget.current}',
  );

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  int? get _value {
    final n = int.tryParse(_count.text.trim());
    return n != null && n >= 1 && n <= 999 && n != widget.current ? n : null;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: 200,
          child: TextField(
            controller: _count,
            keyboardType: TextInputType.number,
            inputFormatters: _digits,
            decoration: const InputDecoration(
              labelText: 'Nombre de pièces',
              hintText: 'ex. 94',
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_value case final n?) widget.onApply(n);
            },
          ),
        ),
        const SizedBox(width: 16),
        SwatchButton(
          onPressed: _value == null ? null : () => widget.onApply(_value!),
          label: widget.current == 0 ? 'Créer les pièces' : 'Changer le nombre',
        ),
      ],
    );
  }
}

/// The declared sprues, one line each: name, parts, copies, edit, delete.
class _SprueList extends StatelessWidget {
  const _SprueList({
    required this.sprues,
    required this.parts,
    required this.selectedId,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Sprue> sprues;
  final List<Part> parts;
  final int? selectedId;
  final ValueChanged<int> onSelect;
  final ValueChanged<Sprue> onEdit;
  final ValueChanged<Sprue> onDelete;

  @override
  Widget build(BuildContext context) {
    if (sprues.isEmpty) {
      return const Align(
        alignment: Alignment.topLeft,
        child: Text(
          'Aucune grappe déclarée.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        itemCount: sprues.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: AppColors.borderLight),
        itemBuilder: (context, i) {
          final s = sprues[i];
          final count = parts.where((p) => p.sprueId == s.id).length;
          final isSelected = s.id == selectedId;
          return Material(
            color: isSelected ? AppColors.background : AppColors.surface,
            child: InkWell(
              onTap: () => onSelect(s.id),
              child: Container(
                height: 60,
                padding: const EdgeInsets.only(left: 16, right: 4),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: isSelected ? AppColors.accent : Colors.transparent,
                      width: 4,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        sprueTitle(s.name),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      [
                        plural(count, 'pièce'),
                        if (s.copies > 1) '× ${s.copies} exemplaires',
                      ].join(' · '),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => onEdit(s),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Modifier ${sprueTitle(s.name)}',
                    ),
                    IconButton(
                      onPressed: () => onDelete(s),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Supprimer ${sprueTitle(s.name)}',
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Right panel: the parts shown, as a grid; an unused part is struck out.
class _PartsPanel extends StatelessWidget {
  const _PartsPanel({
    required this.title,
    required this.parts,
    required this.onPart,
    required this.onAdd,
  });

  final String title;
  final List<Part> parts;
  final ValueChanged<Part> onPart;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              parts.isEmpty
                  ? 'Aucune pièce.'
                  : '${plural(parts.length, 'pièce')}. Touchez une pièce pour '
                        'la marquer inutilisée ou la retirer.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in parts)
                      _PartChip(part: p, onTap: () => onPart(p)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: UnderlineButton(
                onPressed: onAdd,
                icon: Icons.add,
                label: 'Ajouter une pièce',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartChip extends StatelessWidget {
  const _PartChip({required this.part, required this.onTap});

  final Part part;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: part.isUnused
          ? 'Pièce ${part.reference}, inutilisée'
          : 'Pièce ${part.reference}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(NuancierMetrics.radius),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 64),
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Text(
              part.reference,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: part.isUnused ? AppColors.textSecondary : AppColors.text,
                decoration: part.isUnused ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Corrects a sprue: name, number of parts, copies.
class _SprueDialog extends StatefulWidget {
  const _SprueDialog({required this.sprue});

  final Sprue sprue;

  @override
  State<_SprueDialog> createState() => _SprueDialogState();
}

class _SprueDialogState extends State<_SprueDialog> {
  late final _name = TextEditingController(text: widget.sprue.name);
  late final _count = TextEditingController(text: '${widget.sprue.partCount}');
  late final _copies = TextEditingController(text: '${widget.sprue.copies}');

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    _copies.dispose();
    super.dispose();
  }

  _SprueValue? get _value {
    final name = normalizeSprueName(_name.text);
    final count = int.tryParse(_count.text.trim());
    final copies = int.tryParse(_copies.text.trim());
    if (name.isEmpty || name.length > 40) return null;
    if (count == null || count < 0 || count > 999) return null;
    if (copies == null || copies < 1 || copies > 20) return null;
    return (name: name, count: count, copies: copies);
  }

  void _submit() {
    if (_value case final v?) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(sprueTitle(widget.sprue.name)),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Lettre ou nom',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _count,
                    keyboardType: TextInputType.number,
                    inputFormatters: _digits,
                    decoration: const InputDecoration(labelText: 'Pièces'),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _copies,
                    keyboardType: TextInputType.number,
                    inputFormatters: _digits,
                    decoration: const InputDecoration(labelText: 'Exemplaires'),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Moins de pièces : celles en trop sont retirées, sauf si une '
              'couleur y est posée.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      actions: [
        UnderlineButton(
          onPressed: () => Navigator.pop(context),
          label: 'Annuler',
        ),
        SwatchButton(
          onPressed: _value == null ? null : _submit,
          label: 'Enregistrer',
        ),
      ],
    );
  }
}
