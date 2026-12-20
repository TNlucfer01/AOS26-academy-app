// AOS26: widget tests for Assessment results by level and Remind (ticket
// #18), against the fake API client (seam 2).

import 'package:aos_academy_app/domain/models/attempt_review.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/wire_fixtures.dart';
import '../../../testing/models/fake_assessments.dart';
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

  testWidgets('shows tiles, results grouped by level sorted by marks, with Rank in Level N', (tester) async {
    await openResults(tester, 10);
    expect(find.textContaining('Open · ends 18 Jan'), findsOneWidget);
    expect(find.byKey(const Key('results-move-end')), findsOneWidget);

    expect(find.descendant(of: find.byKey(const Key('results-tile-took')), matching: find.text('3/4')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-avg')), matching: find.text('37.7')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-best')), matching: find.text('48/50')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-time')), matching: find.text('08:14')), findsOneWidget);

    final bala = tester.getTopLeft(find.byKey(const Key('result-1-14'))).dy;
    final anu = tester.getTopLeft(find.byKey(const Key('result-1-11'))).dy;
    expect(bala, lessThan(anu), reason: 'Bala has more marks');
    expect(find.text('Rank 1 in Level 1'), findsOneWidget);
    expect(find.text('Rank 2 in Level 1'), findsOneWidget);
    expect(find.text('Rank 1 in Level 5'), findsOneWidget);
    expect(find.text('48/50  08:50'), findsOneWidget);
    expect(find.text('19/20  07:40'), findsOneWidget);
  });

  testWidgets('search box filters results by name or roll no and shows No matches with Clear', (tester) async {
    await openResults(tester, 10);

    await tester.enterText(find.byKey(const Key('results-search')), 'R-14');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('result-1-14')), findsOneWidget);
    expect(find.byKey(const Key('result-1-11')), findsNothing);
    expect(find.byKey(const Key('result-5-16')), findsNothing);

    await tester.enterText(find.byKey(const Key('results-search')), 'nobody-here');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('No matches for "nobody-here".'), findsOneWidget);
    await tester.tap(find.byKey(const Key('results-search-empty-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('result-1-11')), findsOneWidget);
  });

  testWidgets('tapping a row opens Attempt review for that student attempt', (tester) async {
    final weekly = services.api.assessments.firstWhere((a) => a.id == 10);
    final attemptId = weekly.attemptIdFor(11);
    services.api.attemptReviews[attemptId] = (
      academyId: 1,
      payload: WireFixtures.attemptReview(
        FakeAttemptReview(
          id: attemptId,
          academyId: 1,
          assessmentId: 10,
          assessmentName: 'Weekly 13',
          studentId: 11,
          studentName: 'Anu',
          level: 1,
          score: 46,
          accuracyPercent: 92,
          timeTakenSeconds: 492,
          rank: 2,
          questions: const [
            FakeAttemptQuestion(1, 'add_sub', [12, 8, -3], 17, 17, AttemptQuestionResult.right, 4000),
          ],
        ),
      ),
    );
    await openResults(tester, 10);
    await tester.tap(find.byKey(const Key('result-1-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attempt-review-summary')), findsOneWidget);
    expect(find.text('Anu · Weekly 13'), findsOneWidget);
  });

  testWidgets('Hardest questions show per level and open the wrong-students sheet', (tester) async {
    final weekly = services.api.assessments.firstWhere((a) => a.id == 10);
    weekly.hardestQuestions = {
      1: const [
        FakeHardestQuestion(
          position: 12,
          type: 'multiply',
          numbers: [34, 7],
          rightAnswer: 238,
          wrongCount: 2,
          outOf: 2,
          wrongStudents: [
            (studentId: 11, name: 'Anu', rollNo: 'R-11', answerGiven: 228),
            (studentId: 14, name: 'Bala', rollNo: 'R-14', answerGiven: 2380),
          ],
        ),
      ],
    };

    await openResults(tester, 10);
    expect(find.text('Hardest questions'), findsOneWidget);
    expect(find.text('Q12  34 × 7'), findsOneWidget);
    expect(find.text('2/2 wrong'), findsOneWidget);
    expect(find.byKey(const Key('hardest-none-5')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hardest-1-12')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hardest-sheet-title')), findsOneWidget);
    expect(find.text('Level 1 · Q12 · Multiply'), findsOneWidget);
    expect(find.text('34 × 7 = 238'), findsOneWidget);
    expect(find.text('2 of 2 got it wrong'), findsOneWidget);
    expect(find.text('228'), findsOneWidget);
    expect(find.text('2380'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hardest-sheet-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hardest-sheet-title')), findsNothing);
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

  testWidgets('a closed assessment shows Ended, no Close or Move end time, and no Remind', (tester) async {
    services.api.assessments.firstWhere((a) => a.id == 9).results = {11: (score: 40, outOf: 50, seconds: 500)};
    await openResults(tester, 9);
    expect(find.textContaining('Ended '), findsOneWidget);
    expect(find.byKey(const Key('results-close')), findsNothing);
    expect(find.byKey(const Key('results-move-end')), findsNothing);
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
    expect(find.byKey(const Key('results-tile-took')), findsOneWidget);
  });
}
