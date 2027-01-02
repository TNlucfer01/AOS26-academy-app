// AOS26: a browser refresh (or a bookmark) on a screen opened on top of the
// tabs reopens the same screen, because its id is in the URL, run against
// the fake API client (seam 2).

import 'package:aos_academy_app/routing/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../testing/actions.dart';
import '../../testing/app.dart';
import '../../testing/models/fake_assessments.dart';

void main() {
  group('route names', () {
    test('each id is read back from the name it was put in', () {
      expect(Routes.competitionIdIn(Routes.competition(42)), 42);
      expect(Routes.registerStudentsIdIn(Routes.registerStudents(42)), 42);
      expect(Routes.paymentIdIn(Routes.payment(7)), 7);
      expect(Routes.draftAssessmentIdIn(Routes.draftAssessment(9)), 9);
      expect(Routes.assessmentIdIn(Routes.assessment(9)), 9);
    });

    test('names of other screens, and old or mistyped links, have no id', () {
      expect(Routes.competitionIdIn('/competitions/page'), isNull); // the old name
      expect(Routes.competitionIdIn('/competitions/0'), isNull);
      expect(Routes.competitionIdIn(Routes.registerStudents(42)), isNull);
      expect(Routes.registerStudentsIdIn(Routes.competition(42)), isNull);
      expect(Routes.paymentIdIn('/payment'), isNull);
      expect(Routes.assessmentIdIn(Routes.newAssessment), isNull);
      expect(Routes.assessmentIdIn(Routes.draftAssessment(9)), isNull);
      expect(Routes.draftAssessmentIdIn(Routes.assessment(9)), isNull);
      expect(Routes.assessmentIdIn(null), isNull);
    });
  });

  test("a pressed Phone alert that a test has ended opens that test's results", () {
    expect(Routes.forAlert({'page': 'assessment', 'assessmentId': '9'}), Routes.assessment(9));
    expect(Routes.forAlert({'page': 'assessment', 'assessmentId': 'drafts/9'}), isNull);
    expect(Routes.forAlert({'page': 'assessment'}), isNull);
  });

  group('browser refresh', () {
    late FakeServices services;

    setUp(() => services = FakeServices());

    // Logs in (so the token is saved), then starts the app again on [url],
    // as the browser does after a refresh.
    Future<void> refreshOn(WidgetTester tester, String url) async {
      await tester.binding.setSurfaceSize(const Size(500, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pumpAcademyApp(tester, services);
      await logInAsSri(tester);

      tester.binding.platformDispatcher.defaultRouteNameTestValue = url;
      addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
      await reopenAcademyApp(tester, services);
    }

    testWidgets('a competition reopens', (tester) async {
      await refreshOn(tester, Routes.competition(1));
      expect(find.text('Spring Cup'), findsOneWidget);
      expect(find.byKey(const Key('competition-facts')), findsOneWidget);
    });

    testWidgets('Register students reopens, with its competition under it', (tester) async {
      await refreshOn(tester, Routes.registerStudents(1));
      expect(find.text('Register students'), findsOneWidget);

      await tester.tap(find.byKey(const Key('flow-close'))); // #117: X leaves the flow

      await tester.pumpAndSettle();
      expect(find.text('Spring Cup'), findsOneWidget);
      expect(find.byKey(const Key('competition-facts')), findsOneWidget);
    });

    testWidgets('assessment results reopen', (tester) async {
      await refreshOn(tester, Routes.assessment(9));
      expect(find.text('Weekly 12'), findsOneWidget);
      expect(find.byKey(const Key('results-status')), findsOneWidget);
    });

    testWidgets('a draft reopens in the New assessment steps, with its name', (tester) async {
      services.api.assessments.add(FakeAssessment(id: 50, academyId: 1, name: 'Draft for Friday', studentIds: [11]));
      await refreshOn(tester, Routes.draftAssessment(50));
      expect(find.byKey(const Key('new-name')), findsOneWidget);
      expect(find.text('Draft for Friday'), findsOneWidget);
    });

    testWidgets('Edit student opens the app instead of crashing', (tester) async {
      // The student's details were only in memory, so there is nothing to edit.
      await refreshOn(tester, Routes.editStudent);
      expect(tester.takeException(), contains('Could not navigate to initial route'));
      expect(find.widgetWithText(NavigationDestination, 'Students'), findsOneWidget);
    });
  });
}
