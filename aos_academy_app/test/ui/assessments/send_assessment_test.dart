// AOS26: widget tests for step 4, review and Send (ticket #17), against the
// fake API client (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices();
    services.api.students.add(FakeStudent(1, fakeStudent(16, 'Karthik', 5)));
  });

  Future<void> toReview(WidgetTester tester, List<int> studentIds) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tests'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assessments-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    for (final id in studentIds) {
      await tester.tap(find.byKey(Key('new-student-$id')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
  }

  testWidgets('the review shows the test, the students and what Send holds', (tester) async {
    await toReview(tester, [13, 16]);
    expect(find.byKey(const Key('step-current-4')), findsOneWidget);
    expect(find.text('Weekly 14 · 10 min'), findsOneWidget);
    expect(find.text('2 students · Level 2, Level 5'), findsOneWidget);
    expect(find.text('Level 5: 100 questions'), findsOneWidget);
    expect(find.byKey(const Key('review-credits')), findsOneWidget);
    expect(find.byKey(const Key('review-short')), findsNothing);
  });

  testWidgets('Send holds the credits, messages the parents and shows it running', (tester) async {
    await toReview(tester, [13, 16]);
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();

    expect(services.api.parentMessages, ['Anitha: Weekly 14', 'Karthik: Weekly 14']);
    expect(services.api.academies.first.creditsLeft, 163);
    expect(find.text('Weekly 14 is sent. Parents get a message with the link.'), findsOneWidget);
    expect(find.text('Running'), findsNWidgets(2), reason: 'Weekly 13 and the new one');
  });

  testWidgets('short of credits: Send is off, the review says how many are missing', (tester) async {
    services.api.academies.first.creditsLeft = 1;
    await toReview(tester, [13, 16]);
    expect(find.text('You need 2 credits and have 1. 1 credit is missing.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('new-send'))).onPressed, isNull);

    await tester.tap(find.byKey(const Key('review-remove-students')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('step-current-2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('new-student-16')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('review-short')), findsNothing);
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();
    expect(services.api.parentMessages, ['Anitha: Weekly 14']);
  });

  testWidgets('no message went out: Send says so, and does not promise one', (tester) async {
    services.api.messagesGo = false;
    await toReview(tester, [13]);
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Parents get a message'), findsNothing);
    expect(find.textContaining('No message went to the parents'), findsOneWidget);
  });

  testWidgets('Buy extras opens Buy extras', (tester) async {
    services.api.academies.first.creditsLeft = 0;
    await toReview(tester, [13]);
    await tester.tap(find.byKey(const Key('review-buy-addon')));
    await tester.pumpAndSettle();
    expect(find.text('Buy extra students or credits'), findsOneWidget);
  });

  testWidgets("credits spent elsewhere meanwhile: the server's numbers show", (tester) async {
    await toReview(tester, [13, 16]);
    // Another phone sent a test. Send saves the draft first, so its id is the next one.
    final id = 100 + services.api.assessments.length;
    services.api.refuse(
      'POST /assessments/$id/send',
      code: ApiErrorCodes.creditsShort,
      message: 'You need 2 credits and have 1. Remove 1 student or buy an add-on.',
      details: const {
        'needed': 2,
        'have': 1,
        'missing': 1,
        'offers': ['remove_students', 'buy_addon'],
      },
    );
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();
    expect(find.text('You need 2 credits and have 1. 1 credit is missing.'), findsOneWidget);
    expect(services.api.parentMessages, isEmpty);
  });

  testWidgets("when the plan ends meanwhile, Send shows the server's reason and Renew", (tester) async {
    await toReview(tester, [13]);
    services.api.refusePlanEnded('POST /assessments', 'make assessments');
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();
    // Saving the draft first is refused the same way.
    expect(find.textContaining("you can't"), findsOneWidget);
    expect(find.text('Renew'), findsOneWidget);
  });

  testWidgets('credits bought from the review: Send works on the way back', (tester) async {
    services.api.academies.first.creditsLeft = 0;
    await toReview(tester, [13]);
    await tester.tap(find.byKey(const Key('review-buy-addon')));
    await tester.pumpAndSettle();
    services.api.academies.first.creditsLeft = 10;
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('review-short')), findsNothing);
    expect(find.text('Weekly 14 · 10 min'), findsOneWidget, reason: 'the draft is as it was');
    expect(tester.widget<FilledButton>(find.byKey(const Key('new-send'))).onPressed, isNotNull);
  });

  testWidgets("editing a field takes away the server's words about it", (tester) async {
    services.api.refuse('POST /assessments', code: 'INVALID', message: 'Choose another name.', status: 400, field: 'name');
    await toReview(tester, [13]);
    await tester.tap(find.byKey(const Key('new-send')));
    await tester.pumpAndSettle();
    expect(find.text('Choose another name.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 15');
    await tester.pumpAndSettle();
    expect(find.text('Choose another name.'), findsNothing);
  });
}
