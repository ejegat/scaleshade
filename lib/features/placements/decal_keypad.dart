import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Number pad of the "Décal" tool (brick 10b): digits, a letter key for
/// `14a` (touched again: `14b`, `14c`…), a key taking the last character
/// off (held: all), and « Clavier » (or a touch on the display) for any
/// other number (`A12`, `KB-3`). Eric types 14, then touches the printed
/// marker.
class DecalKeypad extends StatelessWidget {
  const DecalKeypad({
    super.key,
    required this.number,
    required this.onKey,
    required this.onKeyboard,
    this.status,
  });

  /// Number typed so far.
  final String number;

  /// Small text at the right of the display (« nouveau sur la planche »,
  /// « déjà posé ét. 5 »).
  final String? status;

  /// A key touched: a digit, "L" (letter), "<" (last character off) or "C"
  /// (all off); see [applyKey].
  final ValueChanged<String> onKey;

  /// « Clavier »: the number typed freely on the tablet's keyboard.
  final VoidCallback onKeyboard;

  /// Longest number kept.
  static const maxLength = 10;

  /// The number after [key] on [number].
  static String applyKey(String number, String key) {
    final last = number.isEmpty ? null : number[number.length - 1];
    final lower = last != null && RegExp('[a-y]').hasMatch(last);
    final upper = last != null && RegExp('[A-Y]').hasMatch(last);
    return switch (key) {
      'C' => '',
      '<' => number.isEmpty ? '' : number.substring(0, number.length - 1),
      'L' when number.isEmpty => number,
      // 14a, then 14b, 14c… (A12 → B12 is typed on the keyboard).
      'L' when lower || upper =>
        number.substring(0, number.length - 1) +
            String.fromCharCode(last.codeUnitAt(0) + 1),
      'L' when last == 'z' => '${number.substring(0, number.length - 1)}a',
      'L' when last == 'Z' => '${number.substring(0, number.length - 1)}A',
      _ when number.length >= maxLength => number,
      'L' => '${number}a',
      _ => '${number == '0' ? '' : number}$key',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _display(),
        const SizedBox(height: 10),
        for (final row in const [
          ['1', '2', '3', '4'],
          ['5', '6', '7', '8'],
          ['9', '0', 'L', '<'],
          ['K'],
        ]) ...[
          Row(
            children: [
              for (final (i, key) in row.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: _key(key)),
              ],
            ],
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _display() {
    final empty = number.isEmpty;
    final display = Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: empty ? AppColors.border : AppColors.text,
          width: empty ? 1 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              empty ? 'Numéro du décalque' : number,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: empty ? null : AppFonts.title,
                fontSize: empty ? 15 : 22,
                fontWeight: empty ? FontWeight.w400 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: empty ? AppColors.textSecondary : AppColors.text,
              ),
            ),
          ),
          if (status case final status? when !empty)
            Flexible(
              flex: 2,
              child: Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      button: true,
      label: 'Taper le numéro au clavier',
      child: GestureDetector(onTap: onKeyboard, child: display),
    );
  }

  Widget _key(String key) {
    final (label, semantics) = switch (key) {
      'K' => (
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.keyboard_outlined, size: 20),
            SizedBox(width: 8),
            Text('Clavier (A12…)', style: TextStyle(fontSize: 14)),
          ],
        ),
        'Taper le numéro au clavier',
      ),
      'L' => (
        const Text('a b…', style: TextStyle(fontSize: 15)),
        'Ajouter une lettre',
      ),
      '<' => (
        const Icon(Icons.backspace_outlined, size: 20),
        'Effacer le dernier caractère',
      ),
      _ => (
        Text(
          key,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        key,
      ),
    };
    return Semantics(
      key: ValueKey('decal-key-$key'),
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: key == 'K' ? onKeyboard : () => onKey(key),
          onLongPress: key == '<' ? () => onKey('C') : null,
          child: SizedBox(height: 44, child: Center(child: label)),
        ),
      ),
    );
  }
}

/// The decal marker of the charter: an ink diamond with the number in
/// white (greyed for a marker linked to a step placement), so it is never
/// taken for a round colour swatch.
class DecalDiamond extends StatelessWidget {
  const DecalDiamond({
    super.key,
    required this.number,
    this.size = 36,
    this.greyed = false,
    this.highlighted = false,
  });

  final String number;
  final double size;
  final bool greyed;

  /// Being moved: orange, as a placed part.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final fill = highlighted
        ? AppColors.accent
        : greyed
        ? AppColors.borderLight
        : AppColors.text;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DiamondPainter(fill),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(size * 0.18),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                number,
                style: TextStyle(
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: greyed && !highlighted
                      ? AppColors.textSecondary
                      : AppColors.surface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiamondPainter extends CustomPainter {
  const _DiamondPainter(this.fill);

  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      )
      ..drawPath(path, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_DiamondPainter old) => old.fill != fill;
}
