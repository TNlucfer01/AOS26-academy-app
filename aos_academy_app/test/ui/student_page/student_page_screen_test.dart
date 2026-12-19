// AOS26: widget tests for A-08 Student page (ticket #10), run against the
// fake API client (seam 2).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_home_activity.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openStudent(WidgetTester tester, int id) async {
    await tester.binding.setSurfaceSize(const Size(500, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('student-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the details, the growth graph and the marks table', (tester) async {
    await openStudent(tester, 11);
    expect(find.text('Anu'), findsWidgets);
    expect(find.text('Kumar'), findsOneWidget);
    expect(find.byKey(const Key('growth-graph')), findsOneWidget);

    expect(find.byKey(const Key('marks-table')), findsOneWidget);
    expect(find.text('Weekly test 2'), findsOneWidget);
    expect(find.text('10 Dec 2026'), findsOneWidget);
    expect(find.text('45 / 50'), findsOneWidget);
    expect(find.text('10:00 (time up)'), findsOneWidget);
    expect(find.text('9:00'), findsOneWidget);
  });

  testWidgets('certificates show when there are any', (tester) async {
    await openStudent(tester, 11);
    expect(find.text('State Abacus 2026'), findsOneWidget);
    expect(find.text('Pre-level · Rank 2 · 12 Dec 2026'), findsOneWidget);
  });

  testWidgets('a student with no tests says so, with no graph or certificates', (tester) async {
    await openStudent(tester, 13);
    expect(find.byKey(const Key('student-no-results')), findsOneWidget);
    expect(find.byKey(const Key('growth-graph')), findsNothing);
    expect(find.text('Certificates'), findsNothing);
  });

  testWidgets('opens from the top student on Home', (tester) async {
    services.api.academies.first.activity = busyHomeActivity; // its top student is id 12
    await tester.binding.setSurfaceSize(const Size(400, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.byKey(const Key('top-level-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-details')), findsOneWidget);
  });
}
