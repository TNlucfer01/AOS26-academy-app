// AOS26: widget tests for Assessment results by level and Remind (ticket
// #18), against the fake API client (seam 2).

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
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tests'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('assessment-$id')));
    await tester.pumpAndSettle();
  }

  testWidgets('shows tiles, results grouped by level sorted by marks, with Rank in Level N', (tester) async {
    await openResults(tester, 10);
    expect(find.text('Running · ends 18 Jan, 8:00 pm'), findsOneWidget);
    expect(find.byKey(const Key('results-move-end')), findsOneWidget);

    expect(find.descendant(of: find.byKey(const Key('results-tile-took')), matching: find.text('3/4')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-avg')), matching: find.text('37.7')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-best')), matching: find.text('48/50')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('results-tile-time')), matching: find.text('8:14')), findsOneWidget);

    final bala = tester.getTopLeft(find.byKey(const Key('result-1-14'))).dy;
    final anu = tester.getTopLeft(find.byKey(const Key('result-1-11'))).dy;
    expect(bala, lessThan(anu), reason: 'Bala has more marks');
    expect(find.text('#1'), findsNWidgets(2));
    expect(find.text('#2'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('result-1-14')), matching: find.text('48/50')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('result-5-16')), matching: find.text('19/20')), findsOneWidget);
  });

  testWidgets('each row shows the time taken under the marks, and a screen reader says it (AD-15)', (tester) async {
    await openResults(tester, 10);
    final row = find.byKey(const Key('result-1-14'));
    final time = find.descendant(of: row, matching: find.text('8:50'));
    expect(time, findsOneWidget);
    expect(
      tester.getTopLeft(time).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byKey(const Key('result-marks-14'))).dy),
    );
    expect(tester.getSemantics(row).label, allOf(contains('48/50'), contains('Time taken 8:50')));
  });

  testWidgets('the end time and its buttons come first, and the search sits above the lists (AD-23)', (tester) async {
    await openResults(tester, 10);
    final inOrder = [
      'results-status',
      'results-move-end',
      'results-tile-took',
      'results-search',
      'results-level-1',
      'results-remind',
    ];
    final tops = [for (final key in inOrder) tester.getTopLeft(find.byKey(Key(key))).dy];
    expect(tops, [...tops]..sort(), reason: inOrder.join(', '));
    expect(
      tester.getTopLeft(find.byKey(const Key('results-add'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('results-tile-took'))).dy),
    );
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
          studentName: 'Anu',
          assessmentName: 'Weekly 13',
          score: 46,
          questions: const [],
        ),
      ),
    );
    await openResults(tester, 10);
    await tester.tap(find.byKey(const Key('result-1-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attempt-review-summary')), findsOneWidget);
    expect(find.text('Anu · Weekly 13'), findsOneWidget);
  });

  testWidgets('Not taken yet is at the bottom, and Remind messages only those parents', (tester) async {
    await openResults(tester, 10);
    expect(find.text('Not taken yet (1)'), findsOneWidget);
    expect(find.text('Anitha · Level 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('results-remind')));
    await tester.pumpAndSettle();
    expect(find.text('Remind the parents of 1 student?'), findsOneWidget);
    expect(find.text("They get a message now that Weekly 13 isn't taken yet."), findsOneWidget);
    await tester.tap(find.byKey(const Key('remind-cancel')));
    await tester.pumpAndSettle();
    expect(services.api.reminded, isEmpty, reason: 'Cancel messages nobody');

    await tester.tap(find.byKey(const Key('results-remind')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remind-confirm')));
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

  testWidgets("Home's last test opens its results", (tester) async {
    services.api.academies.first.activity = busyHomeActivity; // last test is Weekly test 6 (id 9)
    await tester.binding.setSurfaceSize(const Size(400, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.byKey(const Key('home-last-test')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('results-tile-took')), findsOneWidget);
  });
}
