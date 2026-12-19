// AOS26: widget tests for Assessment results by level and Remind (ticket
// #18), against the fake API client (seam 2).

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
    services.api.students.addAll([
      FakeStudent(1, fakeStudent(14, 'Bala', 1)),
      FakeStudent(1, fakeStudent(16, 'Karthik', 5)),
    ]);
    // Weekly 13: Anu (Level 1) has taken it; add Bala (Level 1) and Karthik (Level 5).
    final weekly = services.api.assessments.firstWhere((a) => a.id == 10);
    weekly.studentIds = [11, 13, 14, 16];
    weekly.results = {
      11: (score: 46, outOf: 50, seconds: 492),
      14: (score: 48, outOf: 50, seconds: 530),
      16: (score: 19, outOf: 20, seconds: 460),
    };
  });

  Future<void> openResults(WidgetTester tester, int id) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Assessments'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('assessment-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('results are grouped by level, sorted by marks, with Rank in Level N', (tester) async {
    await openResults(tester, 10);
    expect(find.text('Took 3 of 4 · average 37.7'), findsOneWidget);
    expect(find.textContaining('Running · ends 18 Jan'), findsOneWidget);

    final bala = tester.getTopLeft(find.byKey(const Key('result-1-14'))).dy;
    final anu = tester.getTopLeft(find.byKey(const Key('result-1-11'))).dy;
    expect(bala, lessThan(anu), reason: 'Bala has more marks');
    expect(find.text('Rank 1 in Level 1'), findsOneWidget);
    expect(find.text('Rank 2 in Level 1'), findsOneWidget);
    expect(find.text('Rank 1 in Level 5'), findsOneWidget);
    expect(find.text('48/50  08:50'), findsOneWidget);
    expect(find.text('19/20  07:40'), findsOneWidget);
  });

  testWidgets('tapping a row opens the student page', (tester) async {
    await openResults(tester, 10);
    await tester.tap(find.byKey(const Key('result-1-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-menu')), findsOneWidget);
    expect(find.text('Anu'), findsWidgets);
  });

  testWidgets('Not taken yet is at the bottom, and Remind messages only those parents', (tester) async {
    await openResults(tester, 10);
    expect(find.text('Not taken yet (1)'), findsOneWidget);
    expect(find.text('Anitha · Level 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('results-remind')));
    await tester.pumpAndSettle();
    expect(services.api.reminded, [13]);
    expect(find.text('Reminder sent to the parents of 1 student.'), findsOneWidget);
  });

  testWidgets('a closed assessment has no Remind', (tester) async {
    services.api.assessments.firstWhere((a) => a.id == 9).results = {11: (score: 40, outOf: 50, seconds: 500)};
    await openResults(tester, 9);
    expect(find.text('Not taken yet (1)'), findsOneWidget);
    expect(find.byKey(const Key('results-remind')), findsNothing);
  });

  testWidgets("Home's recent assessment opens its results", (tester) async {
    services.api.academies.first.activity = busyHomeActivity; // lists Weekly test 7 (id 10)
    await tester.binding.setSurfaceSize(const Size(400, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.byKey(const Key('recent-10')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('results-took')), findsOneWidget);
  });
}
