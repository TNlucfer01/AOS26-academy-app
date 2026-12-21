// AOS26: the ONE theme file for the Academy app (AD-19), in ui/core/themes
// as in Flutter's Compass sample layout.
//
// Colours come from the website's roles (front/src/tokens.css in
// TNlucfer01/AOS26): Markitech blue for main buttons, links and the active
// tab, navy, a gold accent used sparingly, and the same text, success,
// warning and danger colours. Inter font, light theme only (D-45), 8 px
// corners, 48 px tall buttons.
//
// Screens use AppColors roles, AppText styles and Theme.of(context), never
// raw colours or font sizes, so a brand change is one edit here (D-42, D-43).

import 'package:material_ui/material_ui.dart';

/// Colour roles, named like the website's tokens (--color-...).
abstract final class AppColors {
  // Backgrounds
  static const bgPage = Color(0xFFF8FAFC); // slate-50
  static const bgSurface = Color(0xFFFFFFFF);
  static const bgSubtle = Color(0xFFF1F5F9); // slate-100
  static const bgBrand = Color(0xFF1B4DB1); // Markitech blue (blue-600)
  static const bgBrandHover = Color(0xFF163F94); // blue-700
  static const bgBrandSubtle = Color(0xFFF1F5FD); // blue-50
  static const bgBrandMuted = Color(0xFFE3EBFA); // blue-100
  static const bgNavy = Color(0xFF0A1B3D); // navy-900
  static const bgAccent = Color(0xFFC9972F); // gold-500, use sparingly
  static const bgAccentSubtle = Color(0xFFFCF7EC); // gold-50
  static const bgSuccessSubtle = Color(0xFFECFDF3);
  static const bgWarningSubtle = Color(0xFFFFF7ED);
  static const bgDangerSubtle = Color(0xFFFEF2F2);
  static const bgDanger = Color(0xFFB91C1C);

  // Text (all pass 4.5:1 on white)
  static const textPrimary = Color(0xFF0F172A); // slate-900
  static const textSecondary = Color(0xFF475569); // slate-600
  static const textMuted = Color(0xFF64748B); // slate-500
  static const textDisabled = Color(0xFF94A3B8); // slate-400
  static const textOnBrand = Color(0xFFFFFFFF);
  static const textBrand = Color(0xFF1B4DB1);
  static const textAccent = Color(0xFF8A5E22); // gold-600
  static const textSuccess = Color(0xFF15803D);
  static const textWarning = Color(0xFFB45309);
  static const textDanger = Color(0xFFB91C1C);
  static const textWarningStrong = Color(0xFF92400E);
  static const textDangerStrong = Color(0xFF991B1B);

  // Borders
  static const borderSubtle = Color(0xFFE2E8F0); // row dividers only
  static const borderDefault = Color(0xFFCBD5E1); // inputs
}

/// Sizes shared by every screen.
abstract final class AppSizes {
  static const radius = 8.0;
  static const buttonHeight = 48.0;
  static const space1 = 4.0;
  static const space2 = 8.0;
  static const space3 = 12.0;
  static const space4 = 16.0;
  static const space6 = 24.0;
  static const space8 = 32.0;
}

/// Text styles. Screens pick one of these (or Theme.of(context).textTheme).
abstract final class AppText {
  static const fontFamily = 'Inter';

  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static const secondary = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  static const error = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textDanger,
  );
}

abstract final class AppTheme {
  static final _shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius));
  static const _buttonSize = Size.fromHeight(AppSizes.buttonHeight);

  /// The only theme: light (D-45).
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.bgBrand,
      onPrimary: AppColors.textOnBrand,
      primaryContainer: AppColors.bgBrandMuted,
      onPrimaryContainer: AppColors.bgNavy,
      secondary: AppColors.bgNavy,
      onSecondary: AppColors.textOnBrand,
      tertiary: AppColors.bgAccent,
      onTertiary: AppColors.textPrimary,
      error: AppColors.textDanger,
      onError: AppColors.textOnBrand,
      errorContainer: AppColors.bgDangerSubtle,
      onErrorContainer: AppColors.textDangerStrong,
      surface: AppColors.bgSurface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderDefault,
      outlineVariant: AppColors.borderSubtle,
    );

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radius),
      borderSide: const BorderSide(color: AppColors.borderDefault),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: AppText.fontFamily,
      scaffoldBackgroundColor: AppColors.bgPage,
      dividerTheme: const DividerThemeData(color: AppColors.borderSubtle, thickness: 1, space: 1),
      // Calmer lists (owner review, 21 Dec 2026): every list row gets the same
      // clear padding and text styles, so no screen looks crowded.
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: AppSizes.space4),
        minVerticalPadding: AppSizes.space3,
        titleTextStyle: AppText.label,
        subtitleTextStyle: AppText.secondary,
        iconColor: AppColors.textSecondary,
      ),
      // Filter chips: quiet outlines that fill with Markitech blue when chosen.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.bgSurface,
        selectedColor: AppColors.bgBrandMuted,
        side: const BorderSide(color: AppColors.borderSubtle),
        shape: const StadiumBorder(),
        labelStyle: AppText.secondary.copyWith(color: AppColors.textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space1),
        checkmarkColor: AppColors.textBrand,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgSurface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppText.heading,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.bgBrand,
          foregroundColor: AppColors.textOnBrand,
          minimumSize: _buttonSize,
          shape: _shape,
          textStyle: AppText.label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textBrand,
          minimumSize: _buttonSize,
          shape: _shape,
          side: const BorderSide(color: AppColors.borderDefault),
          textStyle: AppText.label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textBrand,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          shape: _shape,
          textStyle: AppText.label,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgSurface,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.bgBrand, width: 2)),
        errorBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.textDanger)),
        labelStyle: AppText.secondary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radius),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.bgSurface,
        indicatorColor: AppColors.bgBrandMuted,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? AppColors.bgBrand : AppColors.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppText.fontFamily,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? AppColors.bgBrand : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
