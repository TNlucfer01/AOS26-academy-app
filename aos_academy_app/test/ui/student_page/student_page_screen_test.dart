// AOS26: widget tests for A-08 Student page (ticket #10), run against the
// fake API client (seam 2).

import 'package:aos_academy_app/ui/assessment_results/widgets/assessment_results_screen.dart';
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
    expect(find.text('09:00'), findsOneWidget);
  });

  testWidgets("a row of the marks table opens that test's results", (tester) async {
    await openStudent(tester, 11);
    await tester.tap(find.text('Weekly test 2'));
    await tester.pumpAndSettle();
    expect(find.byType(AssessmentResultsScreen), findsOneWidget);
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

  group('browser refresh', () {
    // The URL the app starts on, as the browser gives it after a refresh.
    void startOnUrl(WidgetTester tester, String url) {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = url;
      addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    }

    testWidgets('the URL holds the student id and reopens the same student', (tester) async {
      await openStudent(tester, 11);
      final route = ModalRoute.of(tester.element(find.byKey(const Key('student-details'))))!;
      expect(route.settings.name, '/students/11');

      startOnUrl(tester, '/students/11');
      await reopenAcademyApp(tester, services);

      expect(find.byKey(const Key('student-details')), findsOneWidget);
      expect(find.text('Kumar'), findsOneWidget);
      expect(find.byKey(const Key('marks-table')), findsOneWidget);
    });

    testWidgets('when the login has ended, the URL opens the login screen', (tester) async {
      startOnUrl(tester, '/students/11');
      await pumpAcademyApp(tester, services); // no saved token

      expect(find.byKey(const Key('login-email')), findsOneWidget);
      expect(find.byKey(const Key('student-details')), findsNothing);
    });

    testWidgets('a URL without a valid id opens the app instead of crashing', (tester) async {
      await openStudent(tester, 11);

      startOnUrl(tester, '/students/page'); // the old URL, which had no id
      await reopenAcademyApp(tester, services);

      // Flutter reports (in debug only) that the route was not found and
      // falls back to the first screen.
      expect(tester.takeException(), contains('Could not navigate to initial route'));
      expect(find.byKey(const Key('student-details')), findsNothing);
      expect(find.widgetWithText(NavigationDestination, 'Students'), findsOneWidget);
    });
  });
}
