// AOS26: widget tests for A-06 Students (ticket #8), run against the fake API
// client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openStudents(WidgetTester tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
  }

  testWidgets("lists the academy's own students: name, then level and status", (tester) async {
    await openStudents(tester);
    expect(find.text('Anu'), findsOneWidget);
    expect(find.text('Kavin'), findsOneWidget);
    expect(find.text('Level 2 · Waiting approval'), findsOneWidget);
    expect(find.text('Arun'), findsNothing, reason: "another academy's student");
  });

  testWidgets('search waits for typing to pause, then asks the server', (tester) async {
    await openStudents(tester);
    final asked = services.api.studentQueries.length;
    await tester.enterText(find.byKey(const Key('students-search')), 'ani');
    await tester.pump(const Duration(milliseconds: 100));
    expect(services.api.studentQueries.length, asked, reason: 'not yet: still typing');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(services.api.studentQueries.last.search, 'ani');
    expect(find.text('Anitha'), findsOneWidget);
    expect(find.text('Kavin'), findsNothing);
  });

  testWidgets("level and status chips filter; status words are the server's", (tester) async {
    await openStudents(tester);
    expect(find.widgetWithText(FilterChip, 'Waiting approval 1'), findsOneWidget);

    // The status chips carry counts now, so the level chips may start off screen.
    await tester.ensureVisible(find.byKey(const Key('students-level-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-level-2')));
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsNothing);
    expect(find.text('Anitha'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('students-status-active')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-status-active')));
    await tester.pumpAndSettle();
    expect(find.text('Kavin'), findsNothing);
    expect(services.api.studentQueries.last.level, 2);
    expect(services.api.studentQueries.last.status, 'active');

    // The chip row scrolls sideways; bring the chip back into view first.
    await tester.ensureVisible(find.byKey(const Key('students-level-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-level-2'))); // tap again: all levels
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsOneWidget);
  });

  testWidgets('the title and status chips count the whole academy, whatever the filters (A-07)', (tester) async {
    await openStudents(tester);
    expect(find.text('Students (3)'), findsOneWidget, reason: "Sri Abacus's own students only");
    expect(find.widgetWithText(FilterChip, 'Waiting approval 1'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Active 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-status-active')));
    await tester.pumpAndSettle();
    expect(find.text('Kavin'), findsNothing, reason: 'the list is narrowed');
    expect(find.text('Students (3)'), findsOneWidget, reason: 'the counts stay put');
    expect(find.widgetWithText(FilterChip, 'Waiting approval 1'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    expect(find.text('Students (3)'), findsNothing, reason: 'Home has its own title');
  });

  testWidgets('no match says so', (tester) async {
    await openStudents(tester);
    expect(find.widgetWithText(FilterChip, 'Pre-level'), findsOneWidget, reason: 'level chips from the server');
    await tester.tap(find.byKey(const Key('students-level-0')));
    await tester.pumpAndSettle();
    expect(find.text('No students match.'), findsOneWidget);
  });

  testWidgets('tapping a row opens the student page', (tester) async {
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-details')), findsOneWidget);
  });
}
