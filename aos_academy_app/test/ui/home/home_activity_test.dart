// AOS26: widget tests for Home activity (ticket #7), run against the fake API
// client (seam 2).

import 'package:aos_academy_app/domain/models/home_activity.dart';
import 'package:aos_academy_app/ui/assessment_results/widgets/assessment_results_screen.dart';
import 'package:aos_academy_app/ui/home/widgets/home_activity_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_home_activity.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    services.api.academies.first.activity = busyHomeActivity;
  });

  Future<void> openHome(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 2400)); // the whole Home at once
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
  }

  testWidgets('Needs you lists waiting students and unpaid entries, each tappable', (tester) async {
    await openHome(tester);
    expect(find.text('2 things need you'), findsOneWidget);
    expect(find.text('Kavin is waiting for approval'), findsOneWidget);
    expect(find.byKey(const Key('needs-approve-31')), findsOneWidget);
    expect(find.text('3 unpaid students · ₹750'), findsOneWidget);
    expect(find.byKey(const Key('needs-pay-4')), findsOneWidget);

    await tester.tap(find.byKey(const Key('needs-student-31')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-search')), findsOneWidget, reason: 'opens the Students tab');
    expect(services.api.studentQueries.last.status, 'waiting_approval',
        reason: 'showing only the students waiting approval, as in the prototype');

    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('needs-competition-4')));
    await tester.pumpAndSettle();
    expect(find.text('Winter Cup'), findsWidgets, reason: "opens that competition's entries");
  });

  testWidgets('Approve does it on Home: it asks, sends the login and shows it once (AD-40)', (tester) async {
    services.api.students.add(FakeStudent(1, fakeStudent(31, 'Kavin', 2, waiting: true)));
    await openHome(tester);
    await tester.tap(find.byKey(const Key('needs-approve-31')));
    await tester.pumpAndSettle();
    expect(find.text('Approve Kavin?'), findsOneWidget);
    final homeReads = services.api.homeCalls;

    await tester.tap(find.byKey(const Key('approve-confirm')));
    await tester.pumpAndSettle();
    expect(find.text("Kavin's login"), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-once-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-tile-students')), findsOneWidget, reason: 'still on Home');
    expect(services.api.homeCalls, greaterThan(homeReads), reason: 'Needs you is read again');
    expect(services.api.students.last.student.waitingApproval, isFalse);
  });

  testWidgets("tapping the last test opens that test's results", (tester) async {
    await openHome(tester);
    await tester.tap(find.byKey(const Key('home-last-test')));
    await tester.pumpAndSettle();
    expect(find.byType(AssessmentResultsScreen), findsOneWidget);
  });

  testWidgets('expired: Add student and New assessment show Renew plan / Not now at once', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openHome(tester);

    await tester.tap(find.byKey(const Key('home-add-student')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plan-ended-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('plan-ended-not-now')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plan-ended-sheet')), findsNothing);
    expect(find.byKey(const Key('home-tile-students')), findsOneWidget, reason: 'still on Home');

    await tester.tap(find.byKey(const Key('home-new-assessment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-ended-renew')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Renew plan'), findsOneWidget);
  });

  testWidgets('expired: Add student and New assessment on their own tabs show the same sheet (AD-4)', (tester) async {
    services.api.academies.first.standing = 'expired';
    await openHome(tester);

    for (final (tab, button) in [('Students', 'students-add'), ('Tests', 'assessments-new')]) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(button)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('plan-ended-sheet')), findsOneWidget, reason: button);
      await tester.tap(find.byKey(const Key('plan-ended-not-now')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('expired: the empty tabs show the sheet too (AD-4)', (tester) async {
    services.api.academies.first.standing = 'expired';
    services.api.students.clear();
    services.api.assessments.clear();
    await openHome(tester);

    for (final (tab, button) in [('Students', 'students-empty-add'), ('Tests', 'assessments-empty-new')]) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(button)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('plan-ended-sheet')), findsOneWidget, reason: button);
      await tester.tap(find.byKey(const Key('plan-ended-not-now')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the last test is one line: who took it and the weighted average (#130)', (tester) async {
    await openHome(tester);
    final row = find.byKey(const Key('home-last-test'));
    expect(find.descendant(of: row, matching: find.text('Weekly test 6')), findsOneWidget);
    // (5 x 82.4 + 3 x 71) / 8 = 78.1, rounded; 8 were sent it (recent list).
    expect(find.descendant(of: row, matching: find.text('8 of 8 took it · average 78.1%')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing, reason: 'the per-level graph is gone');
  });

  testWidgets('Home shows only what the redesign has: no top students or recent list (#130)', (tester) async {
    await openHome(tester);
    expect(find.byKey(const Key('top-level-1')), findsNothing);
    expect(find.byKey(const Key('recent-10')), findsNothing);
    await tester.tap(find.byKey(const Key('home-last-test-see')));
    await tester.pumpAndSettle();
    expect(find.byType(AssessmentResultsScreen), findsOneWidget, reason: 'See results opens the last test');
  });

  testWidgets('Needs you comes above the tiles (#130)', (tester) async {
    await openHome(tester);
    final needs = tester.getTopLeft(find.byKey(const Key('home-needs-you'))).dy;
    final tiles = tester.getTopLeft(find.byKey(const Key('home-tile-students'))).dy;
    expect(needs, lessThan(tiles));
  });

  test('lastTestAverage weights each level by how many took it, and skips empty levels', () {
    const lastTest = LastTest(id: 1, name: 'T', levels: [
      LevelResult(level: 1, took: 1, averageAccuracy: 100),
      LevelResult(level: 2, took: 3, averageAccuracy: 60),
      LevelResult(level: 3, took: 0),
    ]);
    expect(lastTestAverage(lastTest), 70);
    expect(lastTestAverage(const LastTest(id: 2, name: 'U', levels: [])), isNull);
  });

  test('lastTestAverage has one decimal, rounded down', () {
    const lastTest = LastTest(id: 1, name: 'T', levels: [
      LevelResult(level: 1, took: 1, averageAccuracy: 79.5),
      LevelResult(level: 2, took: 1, averageAccuracy: 80),
    ]);
    expect(lastTestAverage(lastTest), 79.7);
  });

  testWidgets('Add student opens Add student; New assessment opens its first step', (tester) async {
    await openHome(tester);
    await tester.tap(find.byKey(const Key('home-new-assessment')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-name')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flow-close'))); // #117: X leaves the flow
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-add-student')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-approve')), findsOneWidget);
  });

  testWidgets('a new academy sees empty parts and no Needs you', (tester) async {
    services.api.academies.first.activity = const HomeActivity();
    await openHome(tester);
    expect(find.byKey(const Key('home-needs-you')), findsNothing);
    expect(find.byKey(const Key('home-last-test')), findsNothing, reason: 'no test yet, so no Last test row');
  });

  testWidgets('if only the activity fails, the tiles still show', (tester) async {
    services.api.activityFails = true;
    await openHome(tester);
    expect(find.byKey(const Key('home-tile-students')), findsOneWidget);
    expect(find.byKey(const Key('home-needs-you')), findsNothing);
  });

  testWidgets("another academy's activity never shows", (tester) async {
    await openHome(tester);
    expect(find.text('Kavin is waiting for approval'), findsOneWidget);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    await logIn(tester, 'star@abacus.test', 'star password');
    expect(find.textContaining('Kavin'), findsNothing);
  });
}
