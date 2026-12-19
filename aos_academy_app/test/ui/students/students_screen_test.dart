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
    expect(find.widgetWithText(FilterChip, 'Waiting approval'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-level-2')));
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsNothing);
    expect(find.text('Anitha'), findsOneWidget);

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

  testWidgets('no match says so', (tester) async {
    await openStudents(tester);
    expect(find.widgetWithText(FilterChip, 'Pre-level'), findsOneWidget, reason: 'level chips from the server');
    await tester.tap(find.byKey(const Key('students-level-0')));
    await tester.pumpAndSettle();
    expect(find.text('No students match.'), findsOneWidget);
  });

  testWidgets('tapping a row says the student page is not available yet', (tester) async {
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('student-11')));
    await tester.pump();
    expect(find.text('The student page is not available yet.'), findsOneWidget);
  });
}
