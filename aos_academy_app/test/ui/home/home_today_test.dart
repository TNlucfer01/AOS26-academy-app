// AOS26: widget tests for what Home points at today (AD-36), run against the
// fake API client (seam 2).

import 'package:aos_academy_app/domain/models/home_today.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openHome(WidgetTester tester, HomeToday today) async {
    services.api.academies.first.today = today;
    await tester.binding.setSurfaceSize(const Size(400, 2400)); // the whole Home at once
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
  }

  final closing = ClosingTest(
    assessmentId: 10,
    name: 'Weekly 14',
    endsAt: DateTime.utc(2027, 1, 20, 14, 30), // 8 pm in India
    notTaken: 5,
  );

  testWidgets('today comes first in Needs you: the exam, then the test that closes', (tester) async {
    await openHome(
      tester,
      HomeToday(
        closingToday: [closing],
        examsToday: const [
          ExamToday(competitionId: 1, name: 'Winter Cup', slots: [(label: '10:00–11:00', students: 3)]),
        ],
      ),
    );
    expect(find.text('2 things need you'), findsOneWidget);
    expect(find.text('Winter Cup is today'), findsOneWidget);
    expect(find.text('3 students at 10:00–11:00'), findsOneWidget);
    expect(find.text('Weekly 14 ends at 8 pm'), findsOneWidget);
    expect(find.text("5 students haven't taken it"), findsOneWidget);

    await tester.tap(find.byKey(const Key('needs-exam-see-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('competition-facts')), findsOneWidget, reason: 'See opens the competition');
  });

  testWidgets('Remind on a test that closes today tells the parents', (tester) async {
    await openHome(tester, HomeToday(closingToday: [closing]));
    await tester.tap(find.byKey(const Key('needs-remind-10')));
    await tester.pumpAndSettle();
    expect(find.text('Remind the parents of 5 students?'), findsOneWidget);
    expect(services.api.reminded, isEmpty, reason: 'nothing goes before the answer');
    await tester.tap(find.byKey(const Key('remind-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reminder sent to the parents of'), findsOneWidget);
  });

  testWidgets('students to check on: three first, then all, and each opens their page', (tester) async {
    await openHome(
      tester,
      const HomeToday(
        studentsToCheckTotal: 4,
        studentsToCheck: [
          StudentToCheck(id: 11, name: 'Anu', level: 1, reasonWords: 'Missed the last 2 tests'),
          StudentToCheck(id: 13, name: 'Anitha', level: 2, reasonWords: 'Accuracy down from 86% to 62%'),
          StudentToCheck(id: 14, name: 'Kumar', level: 2, reasonWords: 'Missed the last 3 tests'),
          StudentToCheck(id: 15, name: 'Devi', level: 2, reasonWords: 'Missed the last 2 tests'),
        ],
      ),
    );
    expect(find.text('Students to check on (4)'), findsOneWidget);
    expect(find.text('Level 1 · Missed the last 2 tests'), findsOneWidget);
    expect(find.byKey(const Key('check-student-15')), findsNothing);
    await tester.tap(find.byKey(const Key('check-show-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('check-student-15')), findsOneWidget);
    expect(find.byKey(const Key('check-show-all')), findsNothing);

    await tester.tap(find.byKey(const Key('check-student-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-details')), findsOneWidget);
  });

  testWidgets('nothing to point at, or an older server: Home as before', (tester) async {
    services.api.refuse('GET /home/today', status: 404, code: 'NOT_FOUND', message: 'No such page.');
    await openHome(tester, const HomeToday());
    expect(find.byKey(const Key('home-tile-students')), findsOneWidget);
    expect(find.byKey(const Key('home-needs-you')), findsNothing);
    expect(find.byKey(const Key('home-students-to-check')), findsNothing);
  });
}
