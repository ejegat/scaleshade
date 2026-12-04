import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Sprue;
import '../../core/theme/app_colors.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/confirm_dialog.dart';
import 'placement_repository.dart';

/// Opens the list of the kit's sprues: letter and number of parts, to add,
/// correct or delete.
Future<void> showSpruesDialog(BuildContext context, {required int kitId}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _SpruesDialog(kitId: kitId),
  );
}

class _SpruesDialog extends ConsumerWidget {
  const _SpruesDialog({required this.kitId});

  final int kitId;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    List<Sprue> sprues, {
    Sprue? sprue,
  }) async {
    final repo = ref.read(placementRepositoryProvider);
    final result = await showDialog<({String letter, int count})>(
      context: context,
      builder: (_) => _SprueForm(sprue: sprue, suggested: _nextLetter(sprues)),
    );
    if (result == null || !context.mounted) return;
    try {
      if (sprue == null) {
        await repo.addSprue(kitId, result.letter, result.count);
      } else {
        await repo.updateSprue(sprue, result.letter, result.count);
      }
    } on DuplicateSprueException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('La grappe ${result.letter} est déjà déclarée.'),
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Sprue sprue) async {
    final yes = await showConfirmDialog(
      context,
      title: 'Supprimer la grappe ${sprue.letter} ?',
      message:
          'Les couleurs déjà posées sur ses pièces restent en place ; '
          'seule la liste des numéros disparaît.',
      confirmLabel: 'Supprimer',
    );
    if (yes) await ref.read(placementRepositoryProvider).deleteSprue(sprue);
  }

  /// Letter after the last declared one: A, B, C…
  static String _nextLetter(List<Sprue> sprues) {
    final singles = [
      for (final s in sprues)
        if (s.letter.length == 1) s.letter.codeUnitAt(0),
    ];
    if (singles.isEmpty) return 'A';
    final next = singles.reduce((a, b) => a > b ? a : b) + 1;
    return next <= 'Z'.codeUnitAt(0) ? String.fromCharCode(next) : '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sprues = ref.watch(spruesProvider(kitId)).value ?? const <Sprue>[];
    final total = sprues.fold(0, (sum, s) => sum + s.partCount);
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
                  ? 'Déclarez chaque grappe avec sa lettre et son nombre de '
                        'pièces : à la pose des couleurs, il suffira de '
                        'toucher le numéro de la pièce.'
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
                        child: Text(
                          sprue.letter,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      title: Text('Grappe ${sprue.letter}'),
                      subtitle: Text(plural(sprue.partCount, 'pièce')),
                      onTap: () => _edit(context, ref, sprues, sprue: sprue),
                      trailing: IconButton(
                        onPressed: () => _delete(context, ref, sprue),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Supprimer la grappe ${sprue.letter}',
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

/// Letter and number of parts of one sprue.
class _SprueForm extends StatefulWidget {
  const _SprueForm({this.sprue, required this.suggested});

  final Sprue? sprue;
  final String suggested;

  @override
  State<_SprueForm> createState() => _SprueFormState();
}

class _SprueFormState extends State<_SprueForm> {
  late final _letter = TextEditingController(
    text: widget.sprue?.letter ?? widget.suggested,
  );
  late final _count = TextEditingController(
    text: widget.sprue?.partCount.toString() ?? '',
  );

  @override
  void dispose() {
    _letter.dispose();
    _count.dispose();
    super.dispose();
  }

  ({String letter, int count})? get _value {
    final letter = _letter.text.trim().toUpperCase();
    final count = int.tryParse(_count.text.trim());
    if (letter.isEmpty || count == null || count < 1 || count > 999) {
      return null;
    }
    return (letter: letter, count: count);
  }

  void _submit() {
    if (_value case final value?) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.sprue == null
            ? 'Nouvelle grappe'
            : 'Grappe ${widget.sprue!.letter}',
      ),
      content: SizedBox(
        width: 400,
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: TextField(
                controller: _letter,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Lettre'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextField(
                controller: _count,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nombre de pièces',
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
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
        FilledButton(
          onPressed: _value == null ? null : _submit,
          child: Text(widget.sprue == null ? 'Ajouter' : 'Enregistrer'),
        ),
      ],
    );
  }
}
