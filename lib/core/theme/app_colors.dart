import 'package:material_ui/material_ui.dart';

/// Colour palette from the validated design charter (docs/screens.md).
abstract final class AppColors {
  static const background = Color(0xFFF4F2EE);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1E2124);
  static const textSecondary = Color(0xFF5F6368);
  static const border = Color(0xFFC9C5BD);
  static const borderLight = Color(0xFFE0DCD4);
  static const accent = Color(0xFFC4561F);

  // Navigation rail.
  static const rail = Color(0xFF1E2124);
  static const railDivider = Color(0xFF3A3F44);
  static const railGroupTitle = Color(0xFF8E9297);
  static const railText = Color(0xFFB9BCC0);
  static const railTextSelected = Color(0xFFF4F2EE);

  // Status colours: background, then text colour where the charter gives one.
  static const inStock = Color(0xFFE3F1EA);
  static const inStockText = Color(0xFF1F5A3F);
  static const closeMatch = Color(0xFFE6EEF8);
  static const closeMatchText = Color(0xFF1C4A7A);
  static const partial = Color(0xFFFBEFD6);
  static const partialText = Color(0xFF6E4A08);
  static const myChoice = Color(0xFFEEE9F7);
  static const myChoiceText = Color(0xFF4A3480);
  static const missing = Color(0xFFFBE4E1);
  static const missingText = Color(0xFF8A231A);
  static const toCheck = Color(0xFFFBEBD9);
  static const toCheckText = Color(0xFF7A3A0C);
}
