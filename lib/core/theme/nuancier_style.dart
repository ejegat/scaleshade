import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Visual tokens for the "Nuancier" (swatch-book) component style.
///
/// Signature of the style:
/// - primary actions are dark ink blocks with an accent stripe on the left,
///   like the edge of a colour card;
/// - secondary actions and status tags are marked with an underline bar;
/// - paint cards show the paint as a full-height colour strip on the left.
///
/// All colours come from [AppColors] (charter in docs/screens.md).
@immutable
class NuancierStyle extends ThemeExtension<NuancierStyle> {
  const NuancierStyle({
    required this.ink,
    required this.onInk,
    required this.accent,
    required this.surface,
    required this.outline,
    required this.mutedText,
    required this.inStock,
    required this.opened,
    required this.missing,
    required this.toBuy,
  });

  /// Fill of the primary button and colour of underlines.
  final Color ink;

  /// Text and icons drawn on [ink].
  final Color onInk;

  /// Brand accent (logo), used only for the stripe of the primary button.
  final Color accent;

  /// Card background.
  final Color surface;

  /// 1 px outlines (cards, swatch edge, type badge).
  final Color outline;

  /// Secondary text (brand, name).
  final Color mutedText;

  final Color inStock;
  final Color opened;
  final Color missing;
  final Color toBuy;

  static const NuancierStyle light = NuancierStyle(
    ink: AppColors.text,
    onInk: AppColors.background,
    accent: AppColors.accent,
    surface: AppColors.surface,
    outline: AppColors.borderLight,
    mutedText: AppColors.textSecondary,
    inStock: AppColors.inStockText,
    opened: AppColors.partialText,
    missing: AppColors.missingText,
    toBuy: AppColors.closeMatchText,
  );

  @override
  NuancierStyle copyWith({
    Color? ink,
    Color? onInk,
    Color? accent,
    Color? surface,
    Color? outline,
    Color? mutedText,
    Color? inStock,
    Color? opened,
    Color? missing,
    Color? toBuy,
  }) {
    return NuancierStyle(
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      accent: accent ?? this.accent,
      surface: surface ?? this.surface,
      outline: outline ?? this.outline,
      mutedText: mutedText ?? this.mutedText,
      inStock: inStock ?? this.inStock,
      opened: opened ?? this.opened,
      missing: missing ?? this.missing,
      toBuy: toBuy ?? this.toBuy,
    );
  }

  @override
  NuancierStyle lerp(ThemeExtension<NuancierStyle>? other, double t) {
    if (other is! NuancierStyle) return this;
    return NuancierStyle(
      ink: Color.lerp(ink, other.ink, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      inStock: Color.lerp(inStock, other.inStock, t)!,
      opened: Color.lerp(opened, other.opened, t)!,
      missing: Color.lerp(missing, other.missing, t)!,
      toBuy: Color.lerp(toBuy, other.toBuy, t)!,
    );
  }
}

/// Fixed metrics of the Nuancier style, on the 4-8-12-16 scale.
abstract final class NuancierMetrics {
  static const double stripeWidth = 6;
  static const double underlineWidth = 3;
  static const double buttonUnderlineWidth = 2;
  static const double swatchWidth = 56;
  static const double radius = 4;

  /// Same height as the charter's filled buttons.
  static const double primaryMinHeight = 52;

  /// Charter minimum (44 px), shared with the rest of the app.
  static const double minTouchTarget = kMinTouchTarget;
  static const double cardMinHeight = 72;
  static const double denseCardMinHeight = 60;

  static const double gapXs = 4;
  static const double gapS = 8;
  static const double gapM = 12;
  static const double gapL = 16;
}

/// Short access: `context.nuancier.ink`.
extension NuancierContext on BuildContext {
  NuancierStyle get nuancier =>
      Theme.of(this).extension<NuancierStyle>() ?? NuancierStyle.light;
}
