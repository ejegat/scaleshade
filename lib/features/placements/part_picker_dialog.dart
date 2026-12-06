import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Part, Sprue;
import '../../core/theme/app_colors.dart';
import '../../core/widgets/pill_button.dart';
import 'placement_repository.dart';

/// A part chosen: its reference ("B12", "26") and, when Eric picked it on
/// a named sprue, that sprue's name.
typedef PickedPart = ({String reference, String? sprue});

/// Asks which part receives a colour: a sprue then one of its declared
/// parts (or a number typed), or a reference typed by hand. Null if
/// cancelled.
Future<PickedPart?> showPartPicker(
  BuildContext context, {
  required String title,
  required List<Sprue> sprues,
  List<Part> parts = const [],
  String? initialReference,
  int? initialSprueId,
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
      initialSprue: sprues
          .where((s) => s.id == initialSprueId)
          .firstOrNull
          ?.name,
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

  /// The kit's declared parts: those of the sprue shown fill its grid;
  /// unused ones are greyed.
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
      // A part of a sprue opens on that sprue.
      if (widget.initialSprue case final sprue? when names.contains(sprue)) {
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
    var reference = normalizePartReference(_typed.text);
    if (reference.isEmpty) return;
    final sprue = _sprue;
    // A number typed on a letter sprue: "12" on B is "B12".
    if (sprue != null &&
        isLetterSprue(sprue) &&
        int.tryParse(reference) != null) {
      reference = '$sprue$reference';
    }
    final named = sprue != null && !isLetterSprue(sprue) ? sprue : null;
    Navigator.pop(context, (reference: reference, sprue: named));
  }

  @override
  Widget build(BuildContext context) {
    final sprue = widget.sprues.where((s) => s.name == _sprue).firstOrNull;
    // The declared parts of the sprue shown, in order.
    final listed = sprue == null
        ? const <Part>[]
        : [
            for (final p in widget.parts)
              if (p.sprueId == sprue.id) p,
          ];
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
            if (listed.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final part in listed)
                    _NumberButton(
                      label: part.reference,
                      selected: part.reference == current,
                      marked: widget.marked.contains(part.reference),
                      unused: part.isUnused,
                      onTap: () => Navigator.pop(context, (
                        reference: part.reference,
                        sprue: null,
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
              // With a grid of parts, the keyboard opens only on demand.
              autofocus: listed.isEmpty,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: sprue == null
                    ? 'Référence de la pièce'
                    : listed.isEmpty
                    ? 'Numéro de la pièce sur ${sprueTitle(sprue.name)}'
                    : 'Autre numéro sur ${sprueTitle(sprue.name)}',
                hintText: sprue != null ? 'ex. 26' : 'ex. B12, PE3',
              ),
              onSubmitted: (_) => _submitTyped(),
            ),
            if (widget.sprues.isEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Astuce : déclarez les pièces de la boîte (onglet '
                '« 4 Pièces ») pour les choisir d’un seul toucher.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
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
