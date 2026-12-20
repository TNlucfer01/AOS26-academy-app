// AOS26: widget tests for the Assessments tab search box (#89), run against
// the fake academy API client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openAssessments(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Assessments'));
    await tester.pumpAndSettle();
  }

  testWidgets('search waits 350 ms, filters by test name, and Clear restores all', (tester) async {
    await openAssessments(tester);

    expect(find.text('Weekly 12'), findsOneWidget);
    expect(find.text('Weekly 13'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('assessments-search')), '12');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Weekly 13'), findsOneWidget, reason: 'not yet: still typing');

    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Weekly 12'), findsOneWidget);
    expect(find.text('Weekly 13'), findsNothing);

    await tester.tap(find.byKey(const Key('assessments-search-clear')));
    await tester.pumpAndSettle();
    expect(find.text('Weekly 12'), findsOneWidget);
    expect(find.text('Weekly 13'), findsOneWidget);
  });

  testWidgets('no matches shows "No matches for ..." and Clear search', (tester) async {
    await openAssessments(tester);

    await tester.enterText(find.byKey(const Key('assessments-search')), 'wekly');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(find.text('No matches for "wekly".'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Clear search'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly 12'), findsOneWidget);
    expect(find.text('Weekly 13'), findsOneWidget);
  });
}
