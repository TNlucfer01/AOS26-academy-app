// AOS26: widget tests for A-09 Student page redesign (AD-24, ticket #84),
// run against the fake API client (seam 2).

import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:aos_academy_app/ui/attempt_review/widgets/attempt_review_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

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

  testWidgets('shows the header card, 4 summary tiles, growth graph and Tests list', (tester) async {
    await openStudent(tester, 11);

    // Header card
    expect(find.byKey(const Key('student-details')), findsOneWidget);
    expect(find.text('Anu'), findsWidgets);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('R-11 · Active'), findsOneWidget);
    expect(find.text('Kumar'), findsOneWidget);
    expect(find.text('98765 43210'), findsOneWidget);

    // 4 tiles: tests taken, average marks, average accuracy, last test
    expect(find.byKey(const Key('student-tiles')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Tests'), findsNWidgets(2), reason: 'the tile and the tab');
    expect(find.text('42.5'), findsOneWidget);
    expect(find.text('Average marks'), findsOneWidget);
    expect(find.text('85%'), findsOneWidget);
    expect(find.text('Correct answers'), findsOneWidget);
    expect(find.text('Dec'), findsOneWidget);
    expect(find.text('Last test'), findsOneWidget);

    // Tests is the first tab; Growth shows the graph
    for (final key in ['student-phone', 'student-tab-tests', 'student-tab-progress', 'student-tab-messages']) {
      expect(tester.getSize(find.byKey(Key(key))).height, 48, reason: '$key is big enough to tap');
    }
    expect(find.byKey(const Key('student-tests')), findsOneWidget);
    expect(find.text('Weekly test 2'), findsOneWidget);
    expect(find.text('10 Dec 2026 · Level 1 · 45/50 · 10:00 (time up)'), findsOneWidget);
    expect(find.text('Weekly test 1'), findsOneWidget);
    expect(find.text('10 Nov 2026 · Pre-level · 40/50 · 9:00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('student-tab-progress')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('growth-graph')), findsOneWidget);
  });

  testWidgets('tapping a test row opens Attempt review', (tester) async {
    await openStudent(tester, 11);
    await tester.tap(find.byKey(const Key('test-row-32')));
    await tester.pumpAndSettle();
    expect(find.byType(AttemptReviewScreen), findsOneWidget);
  });

  testWidgets('Level history lists each promotion with its date and reason', (tester) async {
    final anu = services.api.students.firstWhere((s) => s.student.id == 11);
    anu.levelHistory = [
      LevelChange(
        fromLevelName: 'Pre-level',
        toLevelName: 'Level 1',
        changedAt: DateTime.utc(2026, 12, 5),
        note: 'Passed level test',
      ),
    ];
    await openStudent(tester, 11);
    await tester.tap(find.byKey(const Key('student-tab-progress')));
    await tester.pumpAndSettle();
    expect(find.text('Level history'), findsOneWidget);
    expect(find.text('Pre-level > Level 1'), findsOneWidget);
    expect(find.text('5 Dec 2026 · Passed level test'), findsOneWidget);
    expect(find.textContaining('Certificate'), findsNothing);
  });

  testWidgets('Messages sent lists this family\'s messages with Seen/Not seen and where an email went', (tester) async {
    services.api.familyMessages.addAll([
      FakeFamilyMessage(
        id: 1,
        academyId: 1,
        studentId: 11,
        studentName: 'Anu',
        triggerWords: 'Assessment sent',
        about: 'Weekly 14',
        seenAt: DateTime.utc(2026, 12, 10, 6),
        createdAt: DateTime.utc(2026, 12, 10, 5),
      ),
      FakeFamilyMessage(
        id: 2,
        academyId: 1,
        studentId: 11,
        studentName: 'Anu',
        triggerWords: 'Assessment reminder',
        about: 'Weekly 14',
        createdAt: DateTime.utc(2026, 12, 11, 5),
      ),
      FakeFamilyMessage(
        id: 3,
        academyId: 1,
        studentId: 11,
        studentName: 'Anu',
        trigger: 'login_details',
        triggerWords: 'Login details',
        channel: 'email',
        recipient: 'anu@test.local',
        createdAt: DateTime.utc(2026, 12, 1, 5),
      ),
      FakeFamilyMessage(
        id: 4,
        academyId: 1,
        studentId: 12,
        studentName: 'Kavin',
        triggerWords: 'Assessment sent',
        about: 'Other test',
      ),
    ]);

    await openStudent(tester, 11);
    await tester.tap(find.byKey(const Key('student-tab-messages')));
    await tester.pumpAndSettle();
    expect(find.text('Messages'), findsWidgets, reason: 'Messages is a tab now (#143)');
    expect(find.byKey(const Key('student-message-1')), findsOneWidget);
    expect(find.byKey(const Key('student-message-2')), findsOneWidget);
    expect(find.byKey(const Key('student-message-3')), findsOneWidget);
    expect(find.byKey(const Key('student-message-4')), findsNothing);
    expect(find.text('Weekly 14'), findsNWidgets(2));
    expect(find.text('Login details'), findsOneWidget);
    expect(find.textContaining('Student app · Seen'), findsOneWidget);
    expect(find.textContaining('Student app · Not seen'), findsOneWidget);
    expect(find.textContaining('Email · anu@test.local · Sent'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('student-message-1')));
    await tester.tap(find.byKey(const Key('student-message-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('message-detail-text')), findsOneWidget);
  });

  testWidgets('a student with no tests says so, with no graph or level history', (tester) async {
    await openStudent(tester, 13);
    expect(find.byKey(const Key('student-no-results')), findsOneWidget);
    expect(find.text('No tests taken yet.'), findsOneWidget);
    expect(find.byKey(const Key('growth-graph')), findsNothing);
    expect(find.text('Level history'), findsNothing);
  });

  testWidgets('Change level, Send login and Edit are buttons; the rest is in tabs (#143)', (tester) async {
    await openStudent(tester, 11);
    for (final key in ['student-change-level', 'student-login', 'student-edit']) {
      expect(find.byKey(Key(key)), findsOneWidget);
    }
    expect(find.byKey(const Key('student-tests')), findsOneWidget, reason: 'Tests is the first tab');
    expect(find.byKey(const Key('growth-graph')), findsNothing);
    await tester.tap(find.byKey(const Key('student-tab-progress')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('growth-graph')), findsOneWidget);
    expect(find.byKey(const Key('student-tests')), findsNothing);
  });

  testWidgets('menu hides Delete when the server blocks it', (tester) async {
    await openStudent(tester, 11); // Anu has attempts -> canDelete.ok is false
    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-delete')), findsNothing);
    expect(find.byKey(const Key('student-archive')), findsOneWidget);
  });

  testWidgets('menu shows Delete when the server allows it', (tester) async {
    await openStudent(tester, 13); // Anitha has no attempts -> canDelete.ok is true
    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-delete')), findsOneWidget);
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
      expect(find.text('98765 43210'), findsOneWidget);
      expect(find.byKey(const Key('student-tests')), findsOneWidget);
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
