import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Sprue;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill_button.dart';

/// "Pièce" tool of the placement screen: the declared sprues (the last one
/// used stays chosen) and a number pad. Eric types 28, then touches the
/// part's printed reference on the page. Also the pad of the "Étape" tool
/// (ergonomics lot 7): no sprue, the step taken up shown as « ↩ 8 ».
class PartKeypad extends StatelessWidget {
  const PartKeypad({
    super.key,
    required this.sprues,
    required this.sprue,
    required this.digits,
    required this.reference,
    required this.declared,
    required this.onSprue,
    required this.onKey,
    this.placeholder = 'Numéro de la pièce',
    this.hint,
    this.enabled = true,
  });

  /// Sprues to choose from; empty for a kit in plain numbers.
  final List<Sprue> sprues;

  /// Name of the sprue chosen.
  final String? sprue;

  /// Number typed so far.
  final String digits;

  /// Name of the part typed ("B28", "28"); null while nothing is typed.
  final String? reference;

  /// Whether that part is declared in the "Pièces" tab.
  final bool declared;
  final ValueChanged<String> onSprue;

  /// A key touched: a digit, "C" (clear) or "<" (last digit off); see
  /// [applyKey].
  final ValueChanged<String> onKey;

  /// Shown while nothing is typed.
  final String placeholder;

  /// Small text at the right of the display (« étapes 1 à 8 »).
  final String? hint;

  /// False to grey the keys out (step 1 takes up no step).
  final bool enabled;

  /// The number after [key] on [digits].
  static String applyKey(String digits, String key) => switch (key) {
    'C' => '',
    '<' => digits.isEmpty ? '' : digits.substring(0, digits.length - 1),
    // Four digits are plenty for a part number.
    _ when digits.length >= 4 => digits,
    _ => '${digits == '0' ? '' : digits}$key',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sprues.isNotEmpty) ...[
          const Text(
            'Grappe',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in sprues)
                PillButton(
                  label: s.name,
                  selected: s.name == sprue,
                  onTap: () => onSprue(s.name),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        _display(),
        const SizedBox(height: 12),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['C', '0', '<'],
        ]) ...[
          Row(
            children: [
              for (final (i, key) in row.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _key(key)),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _display() {
    final empty = reference == null;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: empty ? AppColors.border : AppColors.accent,
          width: empty ? 1 : 2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              reference ?? placeholder,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: empty ? null : AppFonts.title,
                fontSize: empty ? 15 : 24,
                fontWeight: empty ? FontWeight.w400 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: empty ? AppColors.textSecondary : AppColors.text,
              ),
            ),
          ),
          if (hint case final hint?)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                hint,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          if (!empty && !declared)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.toCheck,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'non déclarée',
                style: TextStyle(fontSize: 12, color: AppColors.toCheckText),
              ),
            ),
        ],
      ),
    );
  }

  Widget _key(String key) {
    final (label, semantics) = switch (key) {
      'C' => (
        const Text('Effacer', style: TextStyle(fontSize: 14)),
        'Effacer le numéro',
      ),
      '<' => (
        const Icon(Icons.backspace_outlined, size: 22),
        'Effacer le dernier chiffre',
      ),
      _ => (
        Text(
          key,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        key,
      ),
    };
    return Semantics(
      key: ValueKey('keypad-$key'),
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? () => onKey(key) : null,
          child: SizedBox(
            height: 48,
            child: Center(
              child: Opacity(opacity: enabled ? 1 : 0.4, child: label),
            ),
          ),
        ),
      ),
    );
  }
}
