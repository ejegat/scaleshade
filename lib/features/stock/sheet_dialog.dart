/// « Ajouter une planche » and « Modifier la planche » (brick 10d-2): maker,
/// reference, scale and subject of an aftermarket decal sheet; for a new
/// one, its state and whether it is still to buy.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show DecalSheet, DecalSheetState;
import '../../core/theme/nuancier_style.dart';
import '../../core/widgets/filter_tabs.dart';
import '../../core/widgets/labeled_switch.dart';
import '../../core/widgets/nuancier_buttons.dart';
import 'decal_sheets.dart';

/// What the dialog gives back.
typedef SheetInput = ({SheetFields fields, DecalSheetState state, bool toBuy});

/// Asks for a sheet; with [sheet], edits it (no state, no « À acheter »:
/// they change on its card). Null when cancelled or with neither maker nor
/// reference.
Future<SheetInput?> showSheetDialog(
  BuildContext context, {
  DecalSheet? sheet,
}) => showDialog<SheetInput>(
  context: context,
  builder: (_) => _SheetDialog(sheet: sheet),
);

class _SheetDialog extends StatefulWidget {
  const _SheetDialog({required this.sheet});

  final DecalSheet? sheet;

  @override
  State<_SheetDialog> createState() => _SheetDialogState();
}

class _SheetDialogState extends State<_SheetDialog> {
  late final _brand = TextEditingController(text: widget.sheet?.brand);
  late final _reference = TextEditingController(text: widget.sheet?.reference);
  late final _scale = TextEditingController(text: widget.sheet?.scale);
  late final _subject = TextEditingController(text: widget.sheet?.subject);
  var _state = DecalSheetState.fresh;
  var _toBuy = false;

  bool get _editing => widget.sheet != null;

  @override
  void dispose() {
    for (final c in [_brand, _reference, _scale, _subject]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (_brand.text.trim().isEmpty && _reference.text.trim().isEmpty) return;
    Navigator.pop(context, (
      fields: (
        brand: _brand.text,
        reference: _reference.text,
        scale: _scale.text,
        subject: _subject.text,
      ),
      state: _state,
      toBuy: _toBuy,
    ));
  }

  @override
  Widget build(BuildContext context) {
    Widget field(
      TextEditingController controller,
      String label, {
      Key? key,
      bool autofocus = false,
    }) => TextField(
      key: key,
      controller: controller,
      autofocus: autofocus,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label),
      onSubmitted: (_) => _submit(),
    );

    return AlertDialog(
      title: Text(_editing ? 'Modifier la planche' : 'Ajouter une planche'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: field(
                    _brand,
                    'Marque (Cartograf, Eduard…)',
                    key: const Key('sheet-brand'),
                    autofocus: !_editing,
                  ),
                ),
                const SizedBox(width: NuancierMetrics.gapL),
                Expanded(
                  child: field(
                    _reference,
                    'Référence',
                    key: const Key('sheet-reference'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: NuancierMetrics.gapM),
            Row(
              children: [
                SizedBox(width: 140, child: field(_scale, 'Échelle')),
                const SizedBox(width: NuancierMetrics.gapL),
                Expanded(child: field(_subject, 'Sujet (avion, escadrille…)')),
              ],
            ),
            if (!_editing) ...[
              const SizedBox(height: NuancierMetrics.gapL),
              FilterGroup(
                title: 'État',
                child: FilterTabs<DecalSheetState>(
                  options: [
                    for (final state in DecalSheetState.values)
                      FilterOption(state, _capitalized(sheetStateText(state))),
                  ],
                  selected: _state,
                  onSelected: (state) => setState(() => _state = state),
                ),
              ),
              const SizedBox(height: NuancierMetrics.gapM),
              LabeledSwitch(
                key: const Key('sheet-to-buy'),
                label: 'À acheter (sur la liste d’achats)',
                value: _toBuy,
                onChanged: (value) => setState(() => _toBuy = value),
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

String _capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
