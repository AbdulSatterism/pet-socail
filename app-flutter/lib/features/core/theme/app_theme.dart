import 'package:material_ui/material_ui.dart';

import '../data/constants/color_constants.dart';

/// Sizes from docs/02-DESIGN.md, section 1.
abstract final class AppSizes {
  static const sidePadding = 16.0;
  static const inputRadius = 12.0;
  static const cardRadius = 20.0;
  static const sheetRadius = 32.0;
}

const _font = 'Plus Jakarta Sans';

TextStyle _style(double size, double lineHeight, FontWeight weight, Color color) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  height: lineHeight / size,
  fontWeight: weight,
  letterSpacing: 0,
  color: color,
);

ThemeData buildAppTheme() {
  final text = TextTheme(
    headlineSmall: _style(24, 32, FontWeight.w700, AppColors.heading),
    titleLarge: _style(20, 30, FontWeight.w700, AppColors.heading),
    titleMedium: _style(18, 28, FontWeight.w600, AppColors.heading),
    titleSmall: _style(14, 20, FontWeight.w600, AppColors.heading),
    bodyLarge: _style(16, 24, FontWeight.w400, AppColors.text),
    bodyMedium: _style(14, 20, FontWeight.w400, AppColors.text),
    bodySmall: _style(12, 18, FontWeight.w400, AppColors.textMuted),
    labelLarge: _style(16, 24, FontWeight.w600, AppColors.text),
    labelSmall: _style(12, 18, FontWeight.w600, AppColors.text),
  );

  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.inputRadius),
    borderSide: BorderSide(color: color, width: width),
  );

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textMuted,
      error: AppColors.danger,
    ),
    fontFamily: _font,
      textTheme: text,
    scaffoldBackgroundColor: AppColors.backgroundTop,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(color: AppColors.primary),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textMuted,
      selectedLabelStyle: text.labelSmall,
      unselectedLabelStyle: text.labelSmall,
      showUnselectedLabels: false,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.sheetRadius)),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: text.bodyLarge?.copyWith(color: AppColors.textMuted),
      enabledBorder: border(AppColors.buttonSecondary),
      focusedBorder: border(AppColors.primary, 1.5),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 1.5),
    ),
  );
}
