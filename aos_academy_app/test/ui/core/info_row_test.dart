// AOS26: the shared roomy row and status badge (owner review, 21 Dec 2026).

import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:aos_academy_app/ui/core/ui/info_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/fonts.dart';

void main() {
  setUpAll(loadInter);

  Future<void> pumpRow(WidgetTester tester, double width, {VoidCallback? onTap}) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: InfoRow(
                  title: 'Tamil Nadu State Open Abacus and Mental Arithmetic Championship 2027',
                  badge: const StatusBadge(key: Key('badge'), words: 'Registration open', tone: BadgeTone.brand),
                  lines: const [Text('20 Jan 2027 · ₹150 per student'), Text('7 seats left')],
                  onTap: onTap,
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('at 280 px, where a word of the name does not fit beside the badge, it goes under', (tester) async {
    await pumpRow(tester, 280);
    expect(tester.takeException(), isNull);
    final badge = tester.getRect(find.byKey(const Key('badge')));
    expect(badge.top, greaterThanOrEqualTo(tester.getRect(find.textContaining('Tamil Nadu')).bottom));
  });

  for (final width in [375.0, 600.0]) {
    testWidgets('at ${width.toInt()} px nothing overflows and the badge sits beside the name', (tester) async {
      await pumpRow(tester, width);
      expect(tester.takeException(), isNull);
      final badge = tester.getRect(find.byKey(const Key('badge')));
      final name = tester.getRect(find.textContaining('Tamil Nadu'));
      expect(badge.left, greaterThanOrEqualTo(name.right), reason: 'to the right of the name');
      expect(badge.top, lessThan(name.bottom));
      final seats = tester.getRect(find.text('7 seats left'));
      expect(seats.top, greaterThanOrEqualTo(tester.getRect(find.text('20 Jan 2027 · ₹150 per student')).bottom));
    });
  }

  testWidgets('the row has padding all round, and a tap reaches it', (tester) async {
    var taps = 0;
    await pumpRow(tester, 400, onTap: () => taps++);
    final name = tester.getRect(find.textContaining('Tamil Nadu'));
    expect(name.left, AppSizes.space4);
    expect(name.top, AppSizes.space3);
    await tester.tap(find.text('7 seats left'));
    expect(taps, 1);
  });

  testWidgets('a status badge is a label, not a button', (tester) async {
    await pumpRow(tester, 400);
    final badge = find.byKey(const Key('badge'));
    expect(find.descendant(of: badge, matching: find.byType(InkWell)), findsNothing);
    expect(find.descendant(of: badge, matching: find.byType(Chip)), findsNothing);
  });
}
