// AOS26: widget tests for the Assessments tab and New assessment steps 1 to
// 3 with Save as draft (ticket #16), against the fake API client (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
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

  Future<void> openAssessments(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Tests'));
    await tester.pumpAndSettle();
  }

  Future<void> fillDetailsAndPick(WidgetTester tester, List<int> studentIds) async {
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
  }

  testWidgets('the list shows running, then drafts, then closed, only this academy\'s', (tester) async {
    await openAssessments(tester);
    expect(find.byKey(const Key('assessment-10')), findsOneWidget);
    expect(find.byKey(const Key('assessment-9')), findsOneWidget);
    expect(find.byKey(const Key('assessment-30')), findsNothing);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('Ended'), findsOneWidget);
    expect(find.textContaining('1 of 2 took it'), findsOneWidget);
    final running = tester.getTopLeft(find.byKey(const Key('assessment-10'))).dy;
    final closed = tester.getTopLeft(find.byKey(const Key('assessment-9'))).dy;
    expect(running, lessThan(closed));
  });

  testWidgets('step 1 starts with 10 minutes and an end time; Next needs a name', (tester) async {
    await openAssessments(tester);
    await tester.tap(find.byKey(const Key('assessments-new')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('step-current-1')), findsOneWidget);
    expect(find.text('Questions'), findsOneWidget, reason: 'the step bar names each step (#133)');
    expect(tester.widget<TextField>(find.byKey(const Key('new-minutes'))).controller!.text, '10');
    expect(find.textContaining(', 8:00 pm'), findsOneWidget, reason: 'tomorrow at 8 pm by default');
    expect(tester.widget<FilledButton>(find.byKey(const Key('new-next'))).onPressed, isNull);
    expect(find.text('Give the test a name to go on.'), findsOneWidget, reason: 'why Next is off');

    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
    await tester.pump();
    expect(find.byKey(const Key('new-missing')), findsNothing);
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    expect(find.text('Select at least one student to go on.'), findsOneWidget);
  });

  testWidgets('step 2 shows credits left and the level filter', (tester) async {
    await openAssessments(tester);
    await tester.tap(find.byKey(const Key('assessments-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-name')), 'Weekly 14');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();

    expect(find.text('0 selected · 165 credits left'), findsOneWidget);
    expect(find.byKey(const Key('new-student-12')), findsNothing, reason: 'Kavin is waiting approval');
    await tester.tap(find.byKey(const Key('new-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new-level-menu-2')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-student-11')), findsNothing);
    await tester.tap(find.byKey(const Key('new-pick-all')));
    await tester.pump();
    expect(find.text('1 selected · 165 credits left'), findsOneWidget);
  });

  testWidgets('step 3 prefills each level from its usual mix and hides types a level lacks', (tester) async {
    await openAssessments(tester);
    await fillDetailsAndPick(tester, [13, 16]); // Anitha Level 2, Karthik Level 5

    expect(find.text('Level 2 · 1 student'), findsOneWidget);
    expect(find.text('Level 5 · 1 student'), findsOneWidget);
    expect(find.byKey(const Key('new-count-2-addSub')), findsOneWidget);
    expect(find.byKey(const Key('new-count-2-multiply')), findsNothing);
    expect(find.byKey(const Key('new-count-2-divide')), findsNothing);
    expect(tester.widget<TextField>(find.byKey(const Key('new-count-5-multiply'))).controller!.text, '20');
    expect(tester.widget<TextField>(find.byKey(const Key('new-count-2-addSub'))).controller!.text, '100');
  });

  testWidgets('Save as draft keeps name, time, end, students and counts per level', (tester) async {
    await openAssessments(tester);
    await fillDetailsAndPick(tester, [13, 16]);
    await tester.enterText(find.byKey(const Key('new-count-2-addSub')), '20');
    await tester.enterText(find.byKey(const Key('new-count-5-addSub')), '12');
    await tester.enterText(find.byKey(const Key('new-count-5-multiply')), '4');
    await tester.enterText(find.byKey(const Key('new-count-5-divide')), '4');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-save-draft')));
    await tester.pumpAndSettle();

    final d = services.api.savedDrafts.single;
    expect(d.name, 'Weekly 14');
    expect(d.timeLimitMinutes, 10);
    expect(d.studentIds, [13, 16]);
    expect(d.countsByLevel, {
      2: const QuestionCounts(addSub: 20),
      5: const QuestionCounts(addSub: 12, multiply: 4, divide: 4),
    });
    expect(find.text('Weekly 14 is saved as a draft.'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget, reason: 'the list reloaded with the draft');
  });

  testWidgets('a draft opens again with what was saved', (tester) async {
    await openAssessments(tester);
    await fillDetailsAndPick(tester, [13]);
    await tester.enterText(find.byKey(const Key('new-count-2-addSub')), '30');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-save-draft')));
    await tester.pumpAndSettle();
    // Let the "saved" message go, or it covers the Next button at the bottom.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final id = services.api.assessments.last.id;
    await tester.tap(find.byKey(Key('assessment-$id')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const Key('new-name'))).controller!.text, 'Weekly 14');
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected · 165 credits left'), findsOneWidget);
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const Key('new-count-2-addSub'))).controller!.text, '30');
  });

  testWidgets("when the plan ends meanwhile, Save shows the server's reason and Renew", (tester) async {
    services.api.refusePlanEnded('POST /assessments', 'make assessments');
    await openAssessments(tester);
    await fillDetailsAndPick(tester, [13]);
    await tester.tap(find.byKey(const Key('new-save-draft')));
    await tester.pumpAndSettle();
    expect(find.textContaining("you can't make assessments"), findsOneWidget);
    expect(find.text('Renew'), findsOneWidget);
  });

  testWidgets("a type the level has no questions for is refused in the server's words", (tester) async {
    // The bank changed after the form loaded: Level 5 lost its divide questions.
    await openAssessments(tester);
    await fillDetailsAndPick(tester, [16]);
    services.api.refuse(
      'POST /assessments',
      status: 400,
      code: ApiErrorCodes.invalid,
      message: 'Level 5 has no divide questions.',
      field: 'countsByLevel.5.divide',
    );
    await tester.tap(find.byKey(const Key('new-save-draft')));
    await tester.pumpAndSettle();
    expect(find.text('Level 5 has no divide questions.'), findsOneWidget);
  });

  testWidgets('step 2 search filters by name or roll no and keeps ticks', (tester) async {
    await openAssessments(tester);
    await tester.tap(find.byKey(const Key('assessments-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-name')), 'Search check');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-next')));
    await tester.pumpAndSettle();

    // Tick student 13 (Anitha, R-13).
    await tester.tap(find.byKey(const Key('new-student-13')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 selected'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('new-search')), 'R-16');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('new-student-13')), findsNothing);
    expect(find.byKey(const Key('new-student-16')), findsOneWidget);
    expect(find.textContaining('1 selected'), findsOneWidget, reason: 'tick survives search');

    await tester.tap(find.byKey(const Key('new-search-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-student-13')), findsOneWidget);
    expect(find.textContaining('1 selected'), findsOneWidget);
  });
}
