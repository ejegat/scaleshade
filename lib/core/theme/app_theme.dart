import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'nuancier_style.dart';

/// Font families bundled in assets/fonts (see pubspec.yaml).
abstract final class AppFonts {
  static const text = 'Inter';
  static const title = 'SpaceGrotesk';
}

/// Minimum touch target from the charter (44 px).
const double kMinTouchTarget = 44;

ThemeData buildAppTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.accent,
    onPrimary: Colors.white,
    secondary: AppColors.text,
    onSecondary: AppColors.background,
    error: AppColors.missingText,
    onError: Colors.white,
    errorContainer: AppColors.missing,
    onErrorContainer: AppColors.missingText,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.borderLight,
  );

  const titleStyle = TextStyle(
    fontFamily: AppFonts.title,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  final base = ThemeData(
    colorScheme: colorScheme,
    fontFamily: AppFonts.text,
    scaffoldBackgroundColor: AppColors.background,
  );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  return base.copyWith(
    extensions: const [NuancierStyle.light],
    textTheme: base.textTheme.copyWith(
      headlineLarge: titleStyle.copyWith(fontSize: 32),
      headlineMedium: titleStyle.copyWith(fontSize: 24),
      headlineSmall: titleStyle.copyWith(fontSize: 20),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 16),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(kMinTouchTarget, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: buttonShape,
        textStyle: const TextStyle(
          fontFamily: AppFonts.text,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(kMinTouchTarget, 52),
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border),
        shape: buttonShape,
      ),
    ),
    // The accent is kept for the main action of a screen: secondary text
    // buttons, boxes and switches stay neutral.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.text
            : Colors.transparent,
      ),
      side: const BorderSide(color: AppColors.textSecondary, width: 2),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.text
            : AppColors.borderLight,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.surface
            : AppColors.textSecondary,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : AppColors.border,
      ),
    ),
    cardTheme: const CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    // Text fields of the charter: white, rounded, grey border, dark when
    // focused.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.text, width: 2),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.borderLight,
      thickness: 1,
    ),
  );
}
