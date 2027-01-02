// AOS26: design tokens for the Academy app: colours, spacing, corners and
// type. Everything else (the theme, shared components, screens) is built on
// these, so a brand change is an edit here only (D-42, D-43).
//
// Colours are the Bright Markitech theme the owner picked on 21 Dec 2026:
// royal blue for main buttons, links, headers and the active tab, warm amber
// for buttons that take money (AD-42), green for success, on a soft blue-white page. Screens use
// the roles in AppColors, never the Palette.

import 'package:material_ui/material_ui.dart';

/// The raw Bright Markitech colours. Only AppColors reads these.
abstract final class Palette {
  // Royal blue (brand)
  static const blue50 = Color(0xFFEFF4FF);
  static const blue100 = Color(0xFFDBEAFE);
  static const blue600 = Color(0xFF2563EB);
  static const blue700 = Color(0xFF1D4ED8);
  static const blue950 = Color(0xFF172554);

  // Warm amber (accent)
  static const amber50 = Color(0xFFFFFBEB);
  static const amber100 = Color(0xFFFEF3C7);
  static const amber500 = Color(0xFFF59E0B);
  static const amber700 = Color(0xFFB45309);
  static const amber800 = Color(0xFF92400E);

  // Green (success)
  static const emerald50 = Color(0xFFECFDF5);
  static const emerald100 = Color(0xFFD1FAE5);
  static const emerald500 = Color(0xFF10B981);
  static const emerald700 = Color(0xFF047857);

  // Orange (warning), kept apart from the amber accent
  static const orange50 = Color(0xFFFFF7ED);
  static const orange100 = Color(0xFFFFEDD5);
  static const orange700 = Color(0xFFC2410C);
  static const orange800 = Color(0xFF9A3412);

  // Red (danger)
  static const red50 = Color(0xFFFEF2F2);
  static const red100 = Color(0xFFFEE2E2);
  static const red700 = Color(0xFFB91C1C);
  static const red800 = Color(0xFF991B1B);

  // Neutrals
  static const white = Color(0xFFFFFFFF);
  static const pageBlue = Color(0xFFF8FAFF); // soft blue-white page
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate900 = Color(0xFF0F172A);
}

/// Colour roles. Each text role passes 4.5:1 on the backgrounds it is used
/// on (tokens_test.dart checks every pair).
abstract final class AppColors {
  // Backgrounds
  static const bgPage = Palette.pageBlue;
  static const bgSurface = Palette.white;
  static const bgSubtle = Palette.slate100;
  static const bgBrand = Palette.blue600; // royal blue
  static const bgBrandHover = Palette.blue700;
  static const bgBrandSubtle = Palette.blue50;
  static const bgBrandMuted = Palette.blue100;
  static const bgNavy = Palette.blue950;
  static const bgAccent = Palette.amber500; // warm amber, dark text on it
  static const bgAccentSubtle = Palette.amber50;
  static const bgAccentMuted = Palette.amber100;
  static const bgSuccess = Palette.emerald500; // dark text on it
  static const bgSuccessSubtle = Palette.emerald50;
  static const bgSuccessMuted = Palette.emerald100;
  static const bgWarningSubtle = Palette.orange50;
  static const bgWarningMuted = Palette.orange100;
  static const bgDangerSubtle = Palette.red50;
  static const bgDangerMuted = Palette.red100;
  static const bgDanger = Palette.red700;

  // Text
  static const textPrimary = Palette.slate900;
  static const textSecondary = Palette.slate600;
  static const textMuted = Palette.slate500;
  static const textDisabled = Palette.slate400; // disabled only, not for reading
  static const textOnBrand = Palette.white;
  static const textOnAccent = Palette.slate900;
  static const textBrand = Palette.blue600;
  static const textBrandStrong = Palette.blue700; // on the muted blue
  static const textAccent = Palette.amber700;
  static const textAccentStrong = Palette.amber800;
  static const textSuccess = Palette.emerald700;
  static const textWarning = Palette.orange700;
  static const textDanger = Palette.red700;
  static const textWarningStrong = Palette.orange800;
  static const textDangerStrong = Palette.red800;

  // Borders
  static const borderSubtle = Palette.slate200; // row dividers only
  static const borderDefault = Palette.slate500; // buttons and filters: 3:1 on white and the page
  static const borderInput = Palette.slate500; // text boxes and unpicked circles: 3:1 on white
}

/// Spacing and corner sizes shared by every screen.
abstract final class AppSizes {
  static const radius = 8.0;
  static const radiusLarge = 12.0; // cards and callouts
  static const radiusPill = 999.0; // badges
  static const buttonHeight = 48.0;
  static const space1 = 4.0;
  static const space2 = 8.0;
  static const space3 = 12.0;
  static const space4 = 16.0;
  static const space5 = 20.0;
  static const space6 = 24.0;
  static const space8 = 32.0;
}

/// Text styles. Screens pick one of these (or Theme.of(context).textTheme).
abstract final class AppText {
  static const fontFamily = 'Inter';

  /// The login's "Abacus Online" (26/700), as in the design.
  static const display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// A tile's big number, like Home's "42 / 60" (20/700).
  static const stat = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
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
  /// Small chart labels, such as a graph's 0% to 100% axis.
  static const axis = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const error = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textDanger,
  );
}
