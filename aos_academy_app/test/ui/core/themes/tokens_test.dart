// AOS26: the Bright Markitech tokens (owner pick, 21 Dec 2026). Every text
// colour must be readable (WCAG AA, 4.5:1) on each background it sits on.

import 'dart:math' as math;

import 'package:aos_academy_app/ui/core/themes/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _channel(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) => 0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('the picked colours: royal blue, warm amber, green, soft blue-white', () {
    expect(AppColors.bgBrand, const Color(0xFF2563EB));
    expect(AppColors.bgAccent, const Color(0xFFF59E0B));
    expect(AppColors.bgSuccess, const Color(0xFF10B981));
    expect(AppColors.bgPage, const Color(0xFFF8FAFF));
  });

  test('contrast helper matches known values', () {
    expect(contrast(const Color(0xFF000000), const Color(0xFFFFFFFF)), closeTo(21, 0.01));
    expect(contrast(AppColors.textOnBrand, AppColors.bgBrand), closeTo(5.17, 0.02));
  });

  // (name, text, background) for every pairing the app uses.
  const pairs = [
    ('white on royal blue (buttons, headers)', AppColors.textOnBrand, AppColors.bgBrand),
    ('white on darker blue (pressed)', AppColors.textOnBrand, AppColors.bgBrandHover),
    ('white on navy', AppColors.textOnBrand, AppColors.bgNavy),
    ('dark text on amber (accent buttons)', AppColors.textOnAccent, AppColors.bgAccent),
    ('dark text on green', AppColors.textPrimary, AppColors.bgSuccess),
    ('blue links on the page', AppColors.textBrand, AppColors.bgPage),
    ('blue links on white', AppColors.textBrand, AppColors.bgSurface),
    ('blue on the faint blue', AppColors.textBrand, AppColors.bgBrandSubtle),
    ('strong blue on the muted blue (brand badge)', AppColors.textBrandStrong, AppColors.bgBrandMuted),
    ('amber text on white', AppColors.textAccent, AppColors.bgSurface),
    ('amber text on the faint amber', AppColors.textAccent, AppColors.bgAccentSubtle),
    ('strong amber on the muted amber (accent badge)', AppColors.textAccentStrong, AppColors.bgAccentMuted),
    ('green text on white', AppColors.textSuccess, AppColors.bgSurface),
    ('green on the faint green', AppColors.textSuccess, AppColors.bgSuccessSubtle),
    ('green on the muted green (success badge)', AppColors.textSuccess, AppColors.bgSuccessMuted),
    ('warning text on white', AppColors.textWarning, AppColors.bgSurface),
    ('warning on the faint orange', AppColors.textWarning, AppColors.bgWarningSubtle),
    ('strong warning on the muted orange', AppColors.textWarningStrong, AppColors.bgWarningMuted),
    ('danger text on white', AppColors.textDanger, AppColors.bgSurface),
    ('danger on the faint red', AppColors.textDanger, AppColors.bgDangerSubtle),
    ('strong danger on the muted red', AppColors.textDangerStrong, AppColors.bgDangerMuted),
    ('white on the danger button', AppColors.textOnBrand, AppColors.bgDanger),
    ('body text on the page', AppColors.textPrimary, AppColors.bgPage),
    ('secondary text on the page', AppColors.textSecondary, AppColors.bgPage),
    ('secondary text on grey (neutral badge)', AppColors.textSecondary, AppColors.bgSubtle),
    ('muted text on the page', AppColors.textMuted, AppColors.bgPage),
    ('muted text on white', AppColors.textMuted, AppColors.bgSurface),
  ];

  for (final (name, text, background) in pairs) {
    test('readable: $name', () {
      expect(contrast(text, background), greaterThanOrEqualTo(4.5));
    });
  }

  test('spacing steps grow and cards round more than buttons', () {
    const steps = [
      AppSizes.space1,
      AppSizes.space2,
      AppSizes.space3,
      AppSizes.space4,
      AppSizes.space5,
      AppSizes.space6,
      AppSizes.space8,
    ];
    for (var i = 1; i < steps.length; i++) {
      expect(steps[i], greaterThan(steps[i - 1]));
    }
    expect(AppSizes.radiusLarge, greaterThan(AppSizes.radius));
  });
}
