// AOS26: a busy button's spinner can be seen on the greyed-out button, and is
// spoken (UX check, 27 Dec 2026).

import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:aos_academy_app/ui/core/ui/busy_label.dart';
import 'package:aos_academy_app/ui/core/ui/header_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'themes/contrast.dart';

void main() {
  const busy = BusyLabel(busy: true, label: 'Save');

  Future<Color> spinnerOn(WidgetTester tester, Widget button) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: Scaffold(body: Center(child: button))));
    return tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).color!;
  }

  testWidgets('dark on a greyed-out filled or outlined button', (tester) async {
    for (final button in [
      const FilledButton(onPressed: null, child: busy),
      const OutlinedButton(onPressed: null, child: busy),
    ]) {
      final color = await spinnerOn(tester, button);
      expect(contrast(color, AppColors.bgSubtle), greaterThan(4.5), reason: '${button.runtimeType}');
    }
  });

  testWidgets('white on the blue page header', (tester) async {
    final color = await spinnerOn(tester, const HeaderButton(onPressed: null, child: busy));
    expect(contrast(color, AppColors.bgBrand), greaterThan(4.5));
  });

  testWidgets('a screen reader hears Working', (tester) async {
    final handle = tester.ensureSemantics();
    await spinnerOn(tester, const FilledButton(onPressed: null, child: busy));
    expect(find.bySemanticsLabel('Working'), findsOneWidget);
    handle.dispose();
  });
}
