import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Sprue;
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pill_button.dart';
import 'placement_repository.dart';

/// Asks which part receives a colour: a sprue letter then the part number,
/// or a reference typed by hand. Returns the reference ("B12"), or null if
/// cancelled.
Future<String?> showPartPicker(
  BuildContext context, {
  required String title,
  required List<Sprue> sprues,
  String? initialReference,
  String? lastSprue,
  Set<String> marked = const {},
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PartPicker(
      title: title,
      sprues: sprues,
      initialReference: initialReference,
      lastSprue: lastSprue,
      marked: marked,
    ),
  );
}

class _PartPicker extends StatefulWidget {
  const _PartPicker({
    required this.title,
    required this.sprues,
    required this.initialReference,
    required this.lastSprue,
    required this.marked,
  });

  final String title;
  final List<Sprue> sprues;
  final String? initialReference;
  final String? lastSprue;

  /// References already given this colour at this step.
  final Set<String> marked;

  @override
  State<_PartPicker> createState() => _PartPickerState();
}

class _PartPickerState extends State<_PartPicker> {
  late final _typed = TextEditingController(text: widget.initialReference);

  /// Letter of the sprue shown; null for "type the reference".
  late String? _letter = _initialLetter();

  String? _initialLetter() {
    final letters = [for (final s in widget.sprues) s.letter];
    final fromReference = widget.initialReference == null
        ? null
        : sprueOf(widget.initialReference!);
    // A reference that is not "letter + number of a declared sprue" is
    // shown in the text field.
    if (widget.initialReference != null) {
      final number = int.tryParse(
        normalizePartReference(widget.initialReference!)
            .substring(fromReference?.length ?? 0),
      );
      return letters.contains(fromReference) && number != null
          ? fromReference
          : null;
    }
    if (letters.contains(widget.lastSprue)) return widget.lastSprue;
    return letters.firstOrNull;
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _submitTyped() {
    final reference = normalizePartReference(_typed.text);
    if (reference.isNotEmpty) Navigator.pop(context, reference);
  }

  @override
  Widget build(BuildContext context) {
    final sprue = widget.sprues.where((s) => s.letter == _letter).firstOrNull;
    final current = widget.initialReference == null
        ? null
        : normalizePartReference(widget.initialReference!);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 640,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.sprues.isNotEmpty) ...[
              const Text(
                'Grappe',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final s in widget.sprues)
                    PillButton(
                      label: s.letter,
                      selected: s.letter == _letter,
                      onTap: () => setState(() => _letter = s.letter),
                    ),
                  PillButton(
                    label: 'Autre référence',
                    selected: _letter == null,
                    dashed: _letter != null,
                    onTap: () => setState(() => _letter = null),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (sprue != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var n = 1; n <= sprue.partCount; n++)
                        _NumberButton(
                          label: '${sprue.letter}$n',
                          selected: '${sprue.letter}$n' == current,
                          marked: widget.marked.contains('${sprue.letter}$n'),
                          onTap: () =>
                              Navigator.pop(context, '${sprue.letter}$n'),
                        ),
                    ],
                  ),
                ),
              )
            else ...[
              TextField(
                controller: _typed,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Référence de la pièce',
                  hintText: 'ex. B12, PE3',
                ),
                onSubmitted: (_) => _submitTyped(),
              ),
              if (widget.sprues.isEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Astuce : déclarez les grappes de la boîte (onglet '
                  '« 2 Notice », bouton « Grappes ») pour choisir les pièces '
                  'd’un seul toucher.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        if (sprue == null)
          FilledButton(onPressed: _submitTyped, child: const Text('Valider')),
      ],
    );
  }
}

/// A part number of the grid. [marked] parts already have this colour at
/// this step.
class _NumberButton extends StatelessWidget {
  const _NumberButton({
    required this.label,
    required this.selected,
    required this.marked,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool marked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.text
          : marked
          ? AppColors.inStock
          : AppColors.background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 64,
          height: 48,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected
                  ? AppColors.railTextSelected
                  : marked
                  ? AppColors.inStockText
                  : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
