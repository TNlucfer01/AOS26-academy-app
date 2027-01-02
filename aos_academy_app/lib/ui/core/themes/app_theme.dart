// AOS26: the ONE theme for the Academy app (AD-19), in ui/core/themes as in
// Flutter's Compass sample layout. It turns the design tokens in tokens.dart
// into Material's ThemeData. Inter font, light theme only (D-45), 8 px
// corners, 48 px tall buttons.
//
// Screens use AppColors roles, AppText styles and Theme.of(context), never
// raw colours or font sizes, so a brand change is one edit in tokens.dart
// (D-42, D-43).

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

export 'tokens.dart';

abstract final class AppTheme {
  static final _shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius));

  /// More lines than any help line, problem or hint takes.
  static const _everyLine = 20;
  static const _buttonSize = Size.fromHeight(AppSizes.buttonHeight);

  /// A Pay button: amber means it takes money (AD-42).
  static final payButton = FilledButton.styleFrom(
    backgroundColor: AppColors.bgAccent,
    foregroundColor: AppColors.textOnAccent,
  );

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
      borderSide: const BorderSide(color: AppColors.borderInput),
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
      // The title's colour is set here: AppText.label has none, and a list
      // row's title with no colour drew white on white on phones.
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
        minVerticalPadding: AppSizes.space3,
        titleTextStyle: AppText.label.copyWith(color: AppColors.textPrimary),
        subtitleTextStyle: AppText.secondary,
        iconColor: AppColors.textSecondary,
      ),
      // Filter chips: quiet outlines that fill with light royal blue when chosen.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.bgSurface,
        selectedColor: AppColors.bgBrandMuted,
        side: const BorderSide(color: AppColors.borderDefault),
        shape: const StadiumBorder(),
        labelStyle: AppText.secondary.copyWith(color: AppColors.textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space1),
        checkmarkColor: AppColors.textBrandStrong,
      ),
      // Page headers are royal blue with white title and icons (Bright
      // Markitech). Word buttons in a header use HeaderButton.
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bgBrand,
        foregroundColor: AppColors.textOnBrand,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppText.heading.copyWith(color: AppColors.textOnBrand),
        iconTheme: const IconThemeData(color: AppColors.textOnBrand),
        actionsIconTheme: const IconThemeData(color: AppColors.textOnBrand),
      ),
      // Floating buttons (New assessment, Add student, Promote) stand out in
      // warm amber with dark text.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.bgAccent,
        foregroundColor: AppColors.textOnAccent,
        extendedTextStyle: AppText.label,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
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
        // One line is Flutter's default, and it cuts the rest (AD-42).
        helperMaxLines: _everyLine,
        errorMaxLines: _everyLine,
        hintMaxLines: _everyLine,
      ),
      // Dialogs and sheets are white, as in the design, never tinted purple.
      dialogTheme: const DialogThemeData(backgroundColor: AppColors.bgSurface, surfaceTintColor: Colors.transparent),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.bgSurface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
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
