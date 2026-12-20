// AOS26: widget tests for A-18 Attempt review (#82, AD-22) against the fake
// academy API client (seam 2).

import 'package:aos_academy_app/routing/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

Map<String, dynamic> _sampleReview({bool includeSkipped = true}) => {
      'attempt': {
        'id': 101,
        'assessmentId': 10,
        'assessmentName': 'Weekly 14',
        'studentId': 11,
        'studentName': 'Asha K.',
        'level': 2,
        'levelName': 'Level 2',
        'score': 46,
        'outOf': 50,
        'accuracyPercent': 92,
        'timeTakenSeconds': 492,
        'rank': 1,
        'rankWords': 'Rank 1 in Level 2',
      },
      'byType': [
        {'type': 'add_sub', 'label': 'Add/sub', 'right': 18, 'total': 20},
        {'type': 'multiply', 'label': 'Multiply', 'right': 4, 'total': 5},
        {'type': 'divide', 'label': 'Divide', 'right': 4, 'total': 5},
      ],
      'questions': [
        {
          'id': 1,
          'position': 7,
          'type': 'add_sub',
          'sum': '45 + 12 - 8',
          'rightAnswer': '49',
          'answerGiven': '49',
          'status': 'right',
          'timeTakenMs': 6000,
          'slow': false,
        },
        {
          'id': 2,
          'position': 12,
          'type': 'multiply',
          'sum': '34 × 7',
          'rightAnswer': '238',
          'answerGiven': '228',
          'status': 'wrong',
          'timeTakenMs': 21000,
          'slow': true,
        },
        if (includeSkipped)
          {
            'id': 3,
            'position': 31,
            'type': 'divide',
            'sum': '96 / 8',
            'rightAnswer': '12',
            'answerGiven': null,
            'status': 'skipped',
            'timeTakenMs': 0,
            'slow': false,
          },
      ],
    };

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openAttempt(WidgetTester tester, int attemptId) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pushNamed(Routes.attemptReview(attemptId));
    await tester.pumpAndSettle();
  }

  testWidgets('shows summary, by-type totals, slow markers, and Wrong/Skipped filters', (tester) async {
    services.api.attemptReviews[101] = (academyId: 1, payload: _sampleReview());
    await openAttempt(tester, 101);

    expect(find.text('Asha K. · Weekly 14'), findsOneWidget);
    expect(find.text('46/50 · 92% · 8:12'), findsOneWidget);
    expect(find.text('Rank 1 in Level 2'), findsOneWidget);
    expect(find.text('Add/sub 18/20'), findsOneWidget);
    expect(find.text('Multiply 4/5'), findsOneWidget);
    expect(find.text('Divide 4/5'), findsOneWidget);

    expect(find.byKey(const Key('attempt-q-7')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-12')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-31')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-slow-12')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-slow-7')), findsNothing);

    await tester.tap(find.byKey(const Key('attempt-filter-wrong')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attempt-q-12')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-7')), findsNothing);
    expect(find.byKey(const Key('attempt-q-31')), findsNothing);

    await tester.tap(find.byKey(const Key('attempt-filter-skipped')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attempt-q-31')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-12')), findsNothing);
  });

  testWidgets('Skipped chip with none shows empty message', (tester) async {
    services.api.attemptReviews[101] = (academyId: 1, payload: _sampleReview(includeSkipped: false));
    await openAttempt(tester, 101);

    await tester.tap(find.byKey(const Key('attempt-filter-skipped')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing skipped. Every question has an answer.'), findsOneWidget);
  });
}
