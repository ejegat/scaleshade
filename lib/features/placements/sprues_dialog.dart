import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Sprue;
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../steps/step_repository.dart' show ZoneRect;
import 'placement_repository.dart';

/// Opens the list of the kit's sprues: name (printed letter or a name),
/// number of parts and copies, to add, correct or delete.
Future<void> showSpruesDialog(BuildContext context, {required int kitId}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _SpruesDialog(kitId: kitId),
  );
}

/// Adds a sprue (with [zone] on page [pageId] when it was drawn first) or
/// corrects [sprue], after Eric fills in its form. Returns the sprue's id,
/// or null when cancelled or when the name is already declared.
Future<int?> editSprue(
  BuildContext context,
  WidgetRef ref, {
  required int kitId,
  required List<Sprue> sprues,
  Sprue? sprue,
  int? pageId,
  ZoneRect? zone,
}) async {
  final repo = ref.read(placementRepositoryProvider);
  final result = await showDialog<_SprueValue>(
    context: context,
    builder: (_) =>
        _SprueForm(sprue: sprue, suggested: nextSprueLetter(sprues)),
  );
  if (result == null || !context.mounted) return null;
  try {
    if (sprue == null) {
      return await repo.addSprue(
        kitId,
        result.name,
        result.count,
        copies: result.copies,
        pageId: pageId,
        zone: zone,
      );
    }
    await repo.updateSprue(
      sprue,
      result.name,
      result.count,
      copies: result.copies,
    );
    return sprue.id;
  } on DuplicateSprueException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${sprueTitle(normalizeSprueName(result.name))} est déjà '
            'déclarée.',
          ),
        ),
      );
    }
    return null;
  }
}

/// Deletes a sprue once Eric confirms.
Future<void> deleteSprueAsked(
  BuildContext context,
  WidgetRef ref,
  Sprue sprue,
) async {
  final yes = await showConfirmDialog(
    context,
    title: 'Supprimer ${_the(sprue.name)} ?',
    message: isLetterSprue(sprue.name)
        ? 'Les couleurs déjà posées sur ses pièces restent en place ; '
              'seule la liste des numéros disparaît.'
        : 'Les couleurs déjà posées sur ses pièces restent en place ; '
              'ces pièces n’auront plus de grappe.',
    confirmLabel: 'Supprimer',
  );
  if (yes) await ref.read(placementRepositoryProvider).deleteSprue(sprue);
}

/// "la grappe B", or the sprue's name.
String _the(String name) =>
    isLetterSprue(name) ? 'la grappe $name' : '« $name »';

/// Letter after the last declared one: A, B, C… Empty when the sprues have
/// names rather than letters.
String nextSprueLetter(List<Sprue> sprues) {
  if (sprues.any((s) => !isLetterSprue(s.name))) return '';
  final singles = [
    for (final s in sprues)
      if (s.name.length == 1) s.name.codeUnitAt(0),
  ];
  if (singles.isEmpty) return 'A';
  final next = singles.reduce((a, b) => a > b ? a : b) + 1;
  return next <= 'Z'.codeUnitAt(0) ? String.fromCharCode(next) : '';
}

class _SpruesDialog extends ConsumerWidget {
  const _SpruesDialog({required this.kitId});

  final int kitId;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    List<Sprue> sprues, {
    Sprue? sprue,
  }) => editSprue(context, ref, kitId: kitId, sprues: sprues, sprue: sprue);

  Future<void> _delete(BuildContext context, WidgetRef ref, Sprue sprue) =>
      deleteSprueAsked(context, ref, sprue);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sprues = ref.watch(spruesProvider(kitId)).value ?? const <Sprue>[];
    final total = sprues.fold(0, (sum, s) => sum + s.partCount * s.copies);
    return AlertDialog(
      title: const Text('Grappes de la boîte'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              sprues.isEmpty
                  ? 'Déclarez chaque grappe de la boîte : sa lettre, ou un '
                        'nom si la notice n’en imprime pas, et son nombre de '
                        'pièces. À la pose des couleurs, il suffira de '
                        'toucher la grappe puis la pièce.'
                  : '${plural(sprues.length, 'grappe')} · '
                        '${plural(total, 'pièce')}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final sprue in sprues)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: AppColors.background,
                        foregroundColor: AppColors.text,
                        child: isLetterSprue(sprue.name)
                            ? Text(
                                sprue.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            : const Icon(Icons.grid_view, size: 20),
                      ),
                      title: Text(sprueTitle(sprue.name)),
                      subtitle: Text(
                        [
                          plural(sprue.partCount, 'pièce'),
                          if (sprue.copies > 1) '${sprue.copies} exemplaires',
                        ].join(' · '),
                      ),
                      onTap: () => _edit(context, ref, sprues, sprue: sprue),
                      trailing: IconButton(
                        onPressed: () => _delete(context, ref, sprue),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Supprimer ${_the(sprue.name)}',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _edit(context, ref, sprues),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une grappe'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}

typedef _SprueValue = ({String name, int count, int copies});

/// Name, number of parts and copies of one sprue.
class _SprueForm extends StatefulWidget {
  const _SprueForm({this.sprue, required this.suggested});

  final Sprue? sprue;
  final String suggested;

  @override
  State<_SprueForm> createState() => _SprueFormState();
}

class _SprueFormState extends State<_SprueForm> {
  late final _name = TextEditingController(
    text: widget.sprue?.name ?? widget.suggested,
  );
  late final _count = TextEditingController(
    text: widget.sprue?.partCount.toString() ?? '',
  );
  late final _copies = TextEditingController(
    text: (widget.sprue?.copies ?? 1).toString(),
  );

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

  void _submit() {
    if (_value case final value?) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final number = [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: Text(
        widget.sprue == null
            ? 'Nouvelle grappe'
            : sprueTitle(widget.sprue!.name),
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _name,
                    autofocus: widget.suggested.isEmpty,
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
                    autofocus: widget.suggested.isNotEmpty,
                    keyboardType: TextInputType.number,
                    inputFormatters: number,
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
                    inputFormatters: number,
                    decoration: const InputDecoration(labelText: 'Exemplaires'),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'La lettre imprimée sur la grappe (A, B, PE…), ou un nom si la '
              'notice n’en donne pas (ex. Carrosserie). Exemplaires : grappes '
              'identiques dans la boîte.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _value == null ? null : _submit,
          child: Text(widget.sprue == null ? 'Ajouter' : 'Enregistrer'),
        ),
      ],
    );
  }
}
