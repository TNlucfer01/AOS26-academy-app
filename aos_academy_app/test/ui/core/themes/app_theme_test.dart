// AOS26: the one theme file uses the website's colour roles (AD-19).

import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

void main() {
  test('light theme with royal blue (Bright Markitech), Inter, 8 px corners and 48 px buttons', () {
    final theme = AppTheme.light();
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, const Color(0xFF2563EB));
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
    final style = theme.filledButtonTheme.style!;
    expect(style.minimumSize?.resolve({}), const Size.fromHeight(48));
    final shape = style.shape?.resolve({}) as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(8));
  });

  test('the edge of a text box can be seen (WCAG, 3:1)', () {
    final edge = AppTheme.light().inputDecorationTheme.enabledBorder!.borderSide;
    expect(contrast(edge.color, AppColors.bgSurface), greaterThanOrEqualTo(3));
  });
}
