// AOS26: counts stay right on every screen after an action, with no
// pull-to-refresh (#115), run against the fake API client (seam 2). Each
// test does the action on one screen and checks that every other screen
// showing the count read it again: Home's tiles and Needs you, the Students
// title, the Competitions list and the Plan page.

import 'package:aos_academy_app/data/repositories/plan/plan_repository.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/ui/shell/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;
  late int planReloads;

  setUp(() {
    services = FakeServices();
    services.api.students.add(FakeStudent(1, fakeStudent(14, 'Bala', 2)));
    planReloads = 0;
  });

  Future<void> start(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    // The Plan page reloads whenever its repository says so.
    tester.element(find.byType(AppShell)).read<PlanRepository>().addListener(() => planReloads++);
  }

  Future<void> openTab(WidgetTester tester, String tab) async {
    await tester.tap(find.widgetWithText(NavigationDestination, tab));
    await tester.pumpAndSettle();
  }

  testWidgets('Approve: Home, the Students title and the plan all read again', (tester) async {
    await start(tester);
    await openTab(tester, 'Students');
    final home = services.api.homeCalls;
    final lists = services.api.studentQueries.length;

    await tester.tap(find.byKey(const Key('student-approve-12'))); // Kavin, waiting
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('approve-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-once-done')));
    await tester.pumpAndSettle();

    expect(services.api.homeCalls, greaterThan(home), reason: 'Home waiting approval and students used');
    expect(services.api.studentQueries.length, greaterThan(lists), reason: 'the Students title count');
    expect(planReloads, greaterThan(0), reason: 'plan seats used');
  });

  testWidgets('Archive: Home, the Students title and the plan all read again', (tester) async {
    await start(tester);
    await openTab(tester, 'Students');
    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();
    final home = services.api.homeCalls;
    final lists = services.api.studentQueries.length;
    final tests = services.api.assessmentsListCalls;
    final competitions = services.api.competitionsListCalls;

    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-archive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('archive-confirm')));
    await tester.pumpAndSettle();

    expect(services.api.homeCalls, greaterThan(home));
    expect(services.api.studentQueries.length, greaterThan(lists));
    expect(planReloads, greaterThan(0));
    expect(services.api.assessmentsListCalls, greaterThan(tests), reason: 'taken out of tests not started');
    expect(services.api.competitionsListCalls, greaterThan(competitions), reason: 'unpaid entries withdrawn');
  });

  testWidgets('Send assessment: Home credits and the plan read again', (tester) async {
    await start(tester);
    await openTab(tester, 'Tests');
    final home = services.api.homeCalls;
    final messages = services.api.messagesListCalls;
    await tester.tap(find.byKey(const Key('assessments-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new-student-13')));
    await tester.pump();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('new-next')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();

    expect(services.api.homeCalls, greaterThan(home), reason: 'Home credits');
    expect(planReloads, greaterThan(0), reason: 'plan credits');
    expect(services.api.messagesListCalls, greaterThan(messages), reason: 'the parents were messaged');
  });

  testWidgets('Register: Home unpaid entries and the Competitions list read again', (tester) async {
    await start(tester);
    await openTab(tester, 'Competitions');
    final home = services.api.homeCalls;
    final lists = services.api.competitionsListCalls;
    final messages = services.api.messagesListCalls;
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('competition-register')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-student-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('register-save')));
    await tester.pumpAndSettle();

    expect(services.api.homeCalls, greaterThan(home), reason: 'Home unpaid competition');
    expect(services.api.competitionsListCalls, greaterThan(lists), reason: 'competition seats left');
    expect(services.api.messagesListCalls, greaterThan(messages), reason: 'with no fee, the parents were messaged');
  });

  testWidgets('A student edited from a competition: its entries read again', (tester) async {
    await start(tester);
    await openTab(tester, 'Competitions');
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-1'))); // Anu
    await tester.pumpAndSettle();
    final entries = services.api.competitionEntriesCalls;
    final students = tester.element(find.byType(AppShell, skipOffstage: false)).read<StudentsRepository>();
    await students.changeLevel([11], toLevel: 2, reason: 'Finished the book');
    await tester.pumpAndSettle();
    expect(services.api.competitionEntriesCalls, greaterThan(entries), reason: "the entry shows the student's Level");
  });

  testWidgets('An announcement: only Messages reads again', (tester) async {
    await start(tester);
    await openTab(tester, 'Students');
    await tester.tap(find.byKey(const Key('shell-promote')));
    await tester.pumpAndSettle();
    final lists = services.api.studentQueries.length;
    final promote = services.api.promoteQueries.length;
    final messages = services.api.messagesListCalls;
    final students = tester.element(find.byType(AppShell, skipOffstage: false)).read<StudentsRepository>();
    await students.sendAnnouncement('No class on Friday.');
    await tester.pumpAndSettle();
    expect(services.api.messagesListCalls, greaterThan(messages));
    expect(services.api.studentQueries.length, lists);
    expect(services.api.promoteQueries.length, promote);
  });

  testWidgets('Withdraw: the plan reads again, its waiting payment is cancelled', (tester) async {
    await start(tester);
    await openTab(tester, 'Competitions');
    await tester.tap(find.byKey(const Key('competition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-menu-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-withdraw-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('withdraw-confirm')));
    await tester.pumpAndSettle();
    expect(planReloads, greaterThan(0));
  });

  testWidgets('A package change with nothing to pay: Home reads its limits again', (tester) async {
    services.api.academies.first.studentsUsed = 8;
    await start(tester);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-change-package')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('change-package-2')));
    await tester.pumpAndSettle();
    final home = services.api.homeCalls;
    await tester.tap(find.byKey(const Key('change-package-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lose-credits-confirm')));
    await tester.pumpAndSettle();
    expect(services.api.homeCalls, greaterThan(home));
  });

  testWidgets('A payment made whose page did not open: the plan reads again', (tester) async {
    services.links.overAppOpens = false;
    await start(tester);
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-addons')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addon-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Pay ₹').last);
    await tester.pumpAndSettle();
    expect(services.api.addonCalls, hasLength(1));
    expect(find.textContaining("The payment page didn't open"), findsOneWidget);
    expect(planReloads, greaterThan(0), reason: 'the payment is waiting on the plan');
  });
}
