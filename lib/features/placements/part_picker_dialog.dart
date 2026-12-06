import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Part, Sprue;
import '../../core/utils/text_search.dart' show naturalCompare;
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pill_button.dart';
import 'placement_repository.dart';

/// A part chosen: its reference ("B12", "26") and, when Eric picked it on
/// a named sprue, that sprue's name.
typedef PickedPart = ({String reference, String? sprue});

/// Asks which part receives a colour: a sprue then the part (its number on
/// a sprue with a letter, typed on a named sprue), or a reference typed by
/// hand. Null if cancelled.
Future<PickedPart?> showPartPicker(
  BuildContext context, {
  required String title,
  required List<Sprue> sprues,
  List<Part> parts = const [],
  String? initialReference,
  String? initialSprue,
  String? lastSprue,
  Set<String> marked = const {},
}) {
  return showDialog<PickedPart>(
    context: context,
    builder: (_) => _PartPicker(
      title: title,
      sprues: sprues,
      parts: parts,
      initialReference: initialReference,
      initialSprue: initialSprue,
      lastSprue: lastSprue,
      marked: marked,
    ),
  );
}

class _PartPicker extends StatefulWidget {
  const _PartPicker({
    required this.title,
    required this.sprues,
    required this.parts,
    required this.initialReference,
    required this.initialSprue,
    required this.lastSprue,
    required this.marked,
  });

  final String title;
  final List<Sprue> sprues;

  /// The kit's parts: those of the parts plan fill the grid of a named
  /// sprue; unused ones are greyed.
  final List<Part> parts;
  final String? initialReference;

  /// Sprue of the part being changed.
  final String? initialSprue;
  final String? lastSprue;

  /// References already given this colour at this step.
  final Set<String> marked;

  @override
  State<_PartPicker> createState() => _PartPickerState();
}

class _PartPickerState extends State<_PartPicker> {
  late final _typed = TextEditingController(text: widget.initialReference);

  /// Name of the sprue shown; null for "type the reference".
  late String? _sprue = _initialSprue();

  String? _initialSprue() {
    final names = {for (final s in widget.sprues) s.name};
    final reference = widget.initialReference;
    if (reference != null) {
      // A part of a named sprue opens on that sprue.
      if (widget.initialSprue case final sprue?
          when names.contains(sprue) && !isLetterSprue(sprue)) {
        return sprue;
      }
      // "Letter + number of a declared sprue" opens on its numbers; any
      // other reference is shown in the text field.
      final letters = sprueOf(reference);
      final number = int.tryParse(
        normalizePartReference(reference).substring(letters.length),
      );
      return names.contains(letters) && number != null ? letters : null;
    }
    if (names.contains(widget.lastSprue)) return widget.lastSprue;
    return widget.sprues.firstOrNull?.name;
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _submitTyped() {
    final reference = normalizePartReference(_typed.text);
    if (reference.isEmpty) return;
    final named = _sprue != null && !isLetterSprue(_sprue!) ? _sprue : null;
    Navigator.pop(context, (reference: reference, sprue: named));
  }

  @override
  Widget build(BuildContext context) {
    final sprue = widget.sprues.where((s) => s.name == _sprue).firstOrNull;
    final numbers = sprue != null && isLetterSprue(sprue.name);
    final unused = {
      for (final p in widget.parts)
        if (p.isUnused) p.reference,
    };
    // A named sprue lists the parts the plan put in its zone.
    final listed = sprue == null || numbers
        ? const <String>[]
        : ([
            for (final p in widget.parts)
              if (p.sprue == sprue.name && p.fromPlan) p.reference,
          ]..sort(naturalCompare));
    final current = widget.initialReference == null
        ? null
        : normalizePartReference(widget.initialReference!);
    return AlertDialog(
      // The whole content scrolls: long sprues, or the keyboard open.
      scrollable: true,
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
                      label: s.name,
                      selected: s.name == _sprue,
                      onTap: () => setState(() => _sprue = s.name),
                    ),
                  PillButton(
                    label: 'Autre référence',
                    selected: _sprue == null,
                    dashed: _sprue != null,
                    onTap: () => setState(() => _sprue = null),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (numbers)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var n = 1; n <= sprue.partCount; n++)
                    _NumberButton(
                      label: '${sprue.name}$n',
                      selected: '${sprue.name}$n' == current,
                      marked: widget.marked.contains('${sprue.name}$n'),
                      unused: unused.contains('${sprue.name}$n'),
                      onTap: () => Navigator.pop(context, (
                        reference: '${sprue.name}$n',
                        sprue: null,
                      )),
                    ),
                ],
              )
            else ...[
              if (listed.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final reference in listed)
                      _NumberButton(
                        label: reference,
                        selected: reference == current,
                        marked: widget.marked.contains(reference),
                        unused: unused.contains(reference),
                        onTap: () => Navigator.pop(context, (
                          reference: reference,
                          sprue: sprue!.name,
                        )),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                // A new field when the sprue changes, so it takes the focus.
                key: ValueKey(_sprue),
                controller: _typed,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: sprue == null
                      ? 'Référence de la pièce'
                      : listed.isEmpty
                      ? 'Numéro de la pièce sur « ${sprue.name} »'
                      : 'Autre numéro sur « ${sprue.name} »',
                  hintText: sprue != null ? 'ex. 26' : 'ex. B12, PE3',
                ),
                onSubmitted: (_) => _submitTyped(),
              ),
              if (widget.sprues.isEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Astuce : déclarez les grappes de la boîte (onglet '
                  '« 4 Grappes ») pour choisir les pièces d’un seul toucher.',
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
        if (!numbers)
          FilledButton(onPressed: _submitTyped, child: const Text('Valider')),
      ],
    );
  }
}

/// A part number of the grid. [marked] parts already have this colour at
/// this step; [unused] ones are greyed on the parts plan.
class _NumberButton extends StatelessWidget {
  const _NumberButton({
    required this.label,
    required this.selected,
    required this.marked,
    required this.onTap,
    this.unused = false,
  });

  final String label;
  final bool selected;
  final bool marked;
  final bool unused;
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
                  : unused
                  ? AppColors.textSecondary
                  : AppColors.text,
              decoration: unused && !selected
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
