// AOS26: widget tests for Approve all (#200), run against the fake API client
// (seam 2).

import 'package:aos_academy_app/routing/routes.dart';
import 'package:aos_academy_app/ui/core/ui/empty_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    // With Kavin (12), three of the academy's students wait.
    services.api.students.addAll([
      FakeStudent(1, fakeStudent(14, 'Divya', 2, waiting: true)),
      FakeStudent(1, fakeStudent(15, 'Hari', 1, waiting: true)),
    ]);
  });

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)).last);
    await tester.pumpAndSettle();
  }

  Future<void> openWaiting(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-approve-all')), findsNothing, reason: 'only on Waiting approval');
    await tapKey(tester, 'students-status-dropdown');
    await tapKey(tester, 'students-status-waiting_approval');
  }

  testWidgets('asks with the number first; Not now approves nobody', (tester) async {
    await openWaiting(tester);
    expect(find.text('Approve all 3'), findsOneWidget);
    await tapKey(tester, 'students-approve-all');
    expect(find.text('Approve 3 students?'), findsOneWidget);
    expect(find.text('Divya · Level 2'), findsOneWidget);

    await tapKey(tester, 'approve-all-cancel');
    expect(services.api.approveCalls, isEmpty);
    expect(find.text('Approve all 3'), findsOneWidget);
  });

  testWidgets('approves everyone, and names the one whose login did not go', (tester) async {
    services.api.loginFails[14] = const ['whatsapp'];
    await openWaiting(tester);
    await tapKey(tester, 'students-approve-all');
    await tapKey(tester, 'approve-all-confirm');

    expect(find.text('3 students are approved and have a login.'), findsOneWidget);
    expect(find.text('1 login not sent'), findsOneWidget);
    expect(find.text('Divya · R-14'), findsOneWidget);
    expect(find.textContaining('The username is the roll number.'), findsOneWidget);

    await tapKey(tester, 'send-logins-close');
    expect(find.byKey(const Key('students-approve-all')), findsNothing, reason: 'nobody waits any more');
    expect(services.api.students.any((s) => s.academyId == 1 && s.student.waitingApproval), isFalse);
  });

  testWidgets('with nobody waiting it shows the empty look', (tester) async {
    services.api.students.removeWhere((s) => s.student.waitingApproval);
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.approveAll);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(EmptyState, 'No student is waiting approval'), findsOneWidget);
    expect(find.byKey(const Key('approve-all-confirm')), findsNothing);
  });

  testWidgets('no internet: it stops, and the rest go when asked again', (tester) async {
    await openWaiting(tester);
    await tapKey(tester, 'students-approve-all');
    services.api.offline = true;
    await tapKey(tester, 'approve-all-confirm');
    expect(find.text('Sending logins, 0 of 3'), findsOneWidget);
    expect(find.byKey(const Key('refusal-panel')), findsOneWidget);

    services.api.offline = false;
    await tapKey(tester, 'send-logins-resume');
    expect(find.text('3 students are approved and have a login.'), findsOneWidget);
  });
}
