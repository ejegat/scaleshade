/// « Ajouter un consommable » and « Modifier le consommable » (brick 10d):
/// a name, a kind (none, gloss varnish, matt varnish, softener) and, for a
/// new one, its pots.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ConsumableKind;
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_counter.dart';
import 'consumable_kinds.dart';

/// What the dialog gives back.
typedef ConsumableInput = ({
  String name,
  ConsumableKind kind,
  int closed,
  int opened,
});

/// Asks for a consumable. With [name] and [kind] given, edits one: no pots
/// (they change on the stock card). Null when cancelled or nameless.
Future<ConsumableInput?> showConsumableDialog(
  BuildContext context, {
  String? name,
  ConsumableKind kind = ConsumableKind.none,
}) => showDialog<ConsumableInput>(
  context: context,
  builder: (_) => _ConsumableDialog(name: name, kind: kind),
);

class _ConsumableDialog extends StatefulWidget {
  const _ConsumableDialog({required this.name, required this.kind});

  final String? name;
  final ConsumableKind kind;

  @override
  State<_ConsumableDialog> createState() => _ConsumableDialogState();
}

class _ConsumableDialogState extends State<_ConsumableDialog> {
  late final _name = TextEditingController(text: widget.name ?? '');
  late ConsumableKind _kind = widget.kind;
  int _closed = 1;
  int _opened = 0;

  bool get _editing => widget.name != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, (
      name: name,
      kind: _kind,
      closed: _closed,
      opened: _opened,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.nuancier.mutedText);
    return AlertDialog(
      title: Text(
        _editing ? 'Modifier le consommable' : 'Ajouter un consommable',
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('consumable-name'),
              controller: _name,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nom (apprêt gris Tamiya, Micro Sol…)',
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: NuancierMetrics.gapL),
            FilterGroup(
              title: 'Type',
              child: FilterTabs<ConsumableKind>(
                options: [
                  for (final kind in ConsumableKind.values)
                    FilterOption(kind, kind.label),
                ],
                selected: _kind,
                onSelected: (kind) => setState(() => _kind = kind),
              ),
            ),
            const SizedBox(height: NuancierMetrics.gapXs),
            Text(
              'Le type compte pour les besoins des décalques ; « Aucun » pour '
              'le mastic, la colle…',
              style: muted,
            ),
            if (!_editing) ...[
              const SizedBox(height: NuancierMetrics.gapL),
              Row(
                children: [
                  Text('Fermés', style: muted),
                  const SizedBox(width: NuancierMetrics.gapS),
                  NuancierCounter(
                    value: _closed,
                    onDecrement: _closed > 0
                        ? () => setState(() => _closed--)
                        : null,
                    onIncrement: () => setState(() => _closed++),
                    decrementLabel: 'Retirer un pot fermé',
                    incrementLabel: 'Ajouter un pot fermé',
                  ),
                  const SizedBox(width: NuancierMetrics.gapL),
                  Text('Ouverts', style: muted),
                  const SizedBox(width: NuancierMetrics.gapS),
                  NuancierCounter(
                    value: _opened,
                    onDecrement: _opened > 0
                        ? () => setState(() => _opened--)
                        : null,
                    onIncrement: () => setState(() => _opened++),
                    decrementLabel: 'Retirer un pot ouvert',
                    incrementLabel: 'Ajouter un pot ouvert',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        UnderlineButton(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context),
        ),
        SwatchButton(
          label: _editing ? 'Enregistrer' : 'Ajouter',
          onPressed: _submit,
        ),
      ],
    );
  }
}
