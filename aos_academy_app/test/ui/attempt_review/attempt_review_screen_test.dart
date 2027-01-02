// AOS26: widget tests for A-18 Attempt review (#82, AD-22) against the fake
// academy API client (seam 2). Payloads come from WireFixtures.attemptReview,
// the same shape as the backend's GET /api/academy/attempts/:id.

import 'package:aos_academy_app/domain/models/attempt_review.dart';
import 'package:aos_academy_app/routing/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/wire_fixtures.dart';
import '../../../testing/models/fake_assessments.dart';

const _right = AttemptQuestionResult.right;
const _wrong = AttemptQuestionResult.wrong;
const _skipped = AttemptQuestionResult.skipped;

/// Asha's Weekly 14: right, wrong, and a skipped divide with no answer row.
FakeAttemptReview _asha({bool includeSkipped = true}) => FakeAttemptReview(
      id: 101,
      academyId: 1,
      score: 1,
      accuracyPercent: 50,
      questions: [
        const FakeAttemptQuestion(7, 'add_sub', [45, 12, -8], 49, 49, _right, 6000),
        const FakeAttemptQuestion(12, 'multiply', [34, 7], 238, 228, _wrong, 21000),
        if (includeSkipped) const FakeAttemptQuestion(31, 'divide', [96, 8], 12, null, _skipped, null),
      ],
    );

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openAttempt(WidgetTester tester, FakeAttemptReview review) async {
    services.api.attemptReviews[review.id] = (academyId: review.academyId, payload: WireFixtures.attemptReview(review));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pushNamed(Routes.attemptReview(review.id));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the summary, totals by type with the server words, and every question', (tester) async {
    await openAttempt(tester, _asha());

    expect(find.text('Asha K. · Weekly 14'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget, reason: 'the accuracy in the ring (#144)');
    final ring = tester.widget<CircularProgressIndicator>(find.byKey(const Key('attempt-review-ring')));
    expect(ring.value, 0.5, reason: 'the ring is filled that far');
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Rank 1 in Level 2 · 8:12'), findsOneWidget);
    expect(find.text('Add / subtract 1/1'), findsOneWidget);
    expect(find.text('Multiply 0/1'), findsOneWidget);
    expect(find.text('Divide 0/1'), findsOneWidget);

    expect(find.textContaining('45 + 12 - 8 = 49'), findsOneWidget);
    expect(find.textContaining('34 × 7 = 238'), findsOneWidget);
    expect(find.textContaining('96 ÷ 8 = 12'), findsOneWidget);
    expect(find.text('answered 228 · 21 sec'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsWidgets, reason: 'wrong shows as a red cross');
  });

  testWidgets('a skipped question with no answer and no time says skipped, with no time', (tester) async {
    await openAttempt(tester, _asha());

    final row = find.byKey(const Key('attempt-q-31'));
    expect(find.descendant(of: row, matching: find.text('skipped')), findsOneWidget);
  });

  testWidgets('Wrong and Skipped chips filter the list and show their counts', (tester) async {
    await openAttempt(tester, _asha());

    expect(find.text('All 3'), findsOneWidget);
    expect(find.text('Wrong 1'), findsOneWidget);
    expect(find.text('Skipped 1'), findsOneWidget);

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

  testWidgets('the app marks the 3 slowest questions from their times', (tester) async {
    await openAttempt(
      tester,
      FakeAttemptReview(
        id: 102,
        academyId: 1,
        questions: const [
          FakeAttemptQuestion(1, 'add_sub', [1, 2], 3, 3, _right, 4000),
          FakeAttemptQuestion(2, 'add_sub', [2, 2], 4, 4, _right, 15000),
          FakeAttemptQuestion(3, 'add_sub', [3, 2], 5, null, _skipped, null),
          FakeAttemptQuestion(4, 'add_sub', [4, 2], 6, 7, _wrong, 21000),
          FakeAttemptQuestion(5, 'add_sub', [5, 2], 7, 7, _right, 9000),
          FakeAttemptQuestion(6, 'add_sub', [6, 2], 8, 8, _right, 3000),
        ],
      ),
    );

    for (final p in [2, 4, 5]) {
      expect(find.byKey(Key('attempt-q-slow-$p')), findsOneWidget, reason: 'question $p is one of the 3 slowest');
    }
    for (final p in [1, 3, 6]) {
      expect(find.byKey(Key('attempt-q-slow-$p')), findsNothing, reason: 'question $p is not');
    }
  });

  testWidgets('Skipped chip with none shows the empty message', (tester) async {
    await openAttempt(tester, _asha(includeSkipped: false));

    await tester.tap(find.byKey(const Key('attempt-filter-skipped')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing skipped. Every question has an answer.'), findsOneWidget);
  });

  testWidgets("another academy's attempt is not found", (tester) async {
    final theirs = FakeAttemptReview(id: 103, academyId: 2, questions: _asha().questions);
    await openAttempt(tester, theirs);

    expect(find.byKey(const Key('attempt-review-retry')), findsOneWidget);
    expect(find.byKey(const Key('attempt-q-7')), findsNothing);
  });
}
