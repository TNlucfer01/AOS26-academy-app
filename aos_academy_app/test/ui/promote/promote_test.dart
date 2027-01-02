// AOS26: widget tests for the Promote tab (ticket #21) and the log of
// messages sent to families, against the fake API (seam 2).

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/promotion_candidate.dart';
import 'package:aos_academy_app/routing/routes.dart';
import 'package:aos_academy_app/ui/promote/view_models/quick_promote_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/models/fake_assessments.dart';
import '../../../testing/models/fake_students.dart';

void main() {
  late FakeServices services;

  setUp(() {
    services = FakeServices(
      api: FakeApiClient(students: [...defaultFakeStudents(), FakeStudent(1, fakeStudent(14, 'Tara', 8))]),
    );
  });

  Future<void> openPromote(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    // Open Promote directly via its route (Students header now shows Select).
    Navigator.of(tester.element(find.byType(Scaffold).first)).pushNamed(Routes.promote);
    await tester.pumpAndSettle();
  }

  Future<void> tick(WidgetTester tester, int id) async {
    await tester.tap(find.byKey(Key('promote-student-$id')));
    await tester.pumpAndSettle();
  }

  CheckboxListTile row(WidgetTester tester, int id) => tester.widget<CheckboxListTile>(find.byKey(Key('promote-student-$id')));

  testWidgets("each student shows without level or marks subtitle; waiting students don't show", (tester) async {
    await openPromote(tester);

    expect(find.text('Anu'), findsOneWidget);
    expect(find.text('Anitha'), findsOneWidget);
    expect(find.text('Level 1 · Average 42.5/50 over 2 tests'), findsNothing);
    expect(find.text('Level 2 · No tests yet'), findsNothing);
    expect(find.byKey(const Key('promote-student-12')), findsNothing, reason: 'Kavin is waiting approval');
    expect(find.text('Arun'), findsNothing, reason: "another academy's student");
    expect(find.text('Level 8, the top level · No tests yet'), findsNothing);
    expect(row(tester, 14).onChanged, isNull, reason: 'Level 8 is the top, so it cannot be ticked');
    expect(
      tester.getCenter(find.byType(Checkbox).first).dx,
      lessThan(tester.getTopLeft(find.text('Anu')).dx),
      reason: 'ticks are on the left everywhere (AD-42)',
    );
  });

  testWidgets('filters for marks, several tests and one level go to the server', (tester) async {
    await openPromote(tester);

    await tester.tap(find.byKey(const Key('promote-marks')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('80% or more').last);
    await tester.pumpAndSettle();
    expect(services.api.promoteQueries.last, {'minAccuracy': '80'});
    expect(find.text('Anu'), findsOneWidget);
    expect(find.text('Anitha'), findsNothing, reason: 'no tests, so no marks');

    await tester.tap(find.byKey(const Key('promote-tests')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-test-9')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-test-10')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-tests-done')));
    await tester.pumpAndSettle();
    expect(services.api.promoteQueries.last, {'minAccuracy': '80', 'assessmentIds': '9,10'});

    await tester.tap(find.byKey(const Key('promote-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-level-menu-2')).last);
    await tester.pumpAndSettle();
    expect(services.api.promoteQueries.last, {'level': '2', 'minAccuracy': '80', 'assessmentIds': '9,10'});
    expect(find.text('No students match.'), findsOneWidget);
  });

  testWidgets('a ticked student stays ticked when a filter hides them', (tester) async {
    await openPromote(tester);
    Future<void> level(int level) async {
      await tester.tap(find.byKey(const Key('promote-level-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('promote-level-menu-$level')).last);
      await tester.pumpAndSettle();
    }

    await level(1);
    await tick(tester, 11);
    await level(2);
    await tick(tester, 13);
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('promote-open')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('promote-reason')), 'Term 1 results');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();
    expect(services.api.promotes.single.studentIds, unorderedEquals([11, 13]));
    expect(find.byKey(const Key('promote-bar')), findsNothing);
  });

  testWidgets('Promote lists the ticked students, takes a reason and moves each up one level', (tester) async {
    await openPromote(tester);
    await tick(tester, 11);
    await tick(tester, 13);
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('promote-open')));
    await tester.pumpAndSettle();
    expect(find.text('Promote 2 students?'), findsOneWidget);
    expect(find.text('Anu: Level 1 to Level 2'), findsOneWidget);
    expect(find.text('Anitha: Level 2 to Level 3'), findsOneWidget);
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(tester.getSemantics(find.byKey(const Key('promote-reason'))).label, startsWith('Reason'));
    handle.dispose();

    expect(find.text('Passed the level test'), findsOneWidget, reason: 'the usual reason is filled in (AD-40)');
    await tester.enterText(find.byKey(const Key('promote-reason')), '');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Say why they are promoted.'), findsOneWidget);
    expect(services.api.promotes, isEmpty);

    await tester.enterText(find.byKey(const Key('promote-reason')), 'Term 1 results');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('promote-dialog')), findsNothing);
    expect(find.text('2 students promoted.'), findsOneWidget);
    expect(services.api.promotes.single.studentIds, [11, 13]);
    expect(services.api.promotes.single.reason, 'Term 1 results');
    expect(services.api.promotes.single.fromLevels, {'11': 1, '13': 2}, reason: 'the levels the sheet showed');
    expect(find.byKey(const Key('promote-bar')), findsNothing, reason: 'the ticks are cleared');
    final anu = services.api.students.firstWhere((s) => s.student.id == 11);
    final anitha = services.api.students.firstWhere((s) => s.student.id == 13);
    expect(anu.student.level, 2);
    expect(anitha.student.level, 3);
  });

  testWidgets('a student who has moved since: the list reloads, and the sheet never sends a level it does not show', (
    tester,
  ) async {
    await openPromote(tester);
    await tick(tester, 11);
    await tester.tap(find.byKey(const Key('promote-open')));
    await tester.pumpAndSettle();
    expect(find.textContaining('to Level 2?'), findsOneWidget);
    // Someone moves Anu up on the website while the sheet is open.
    final anu = services.api.students.firstWhere((s) => s.student.id == 11);
    anu.student = fakeStudent(11, 'Anu', 2);
    services.api.refuse(
      'POST /promote',
      code: ApiErrorCodes.levelChanged,
      message: 'Anu is now in Level 2. Check the list and promote again.',
    );
    final reads = services.api.promoteQueries.length;
    await tester.enterText(find.byKey(const Key('promote-reason')), 'Term 1');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Anu is now in Level 2. Check the list and promote again.'), findsOneWidget);
    expect(services.api.promoteQueries.length, reads + 1, reason: 'the list behind reloads');

    // The sheet still says "to Level 2", so it must still send Level 1.
    services.api.allow('POST /promote');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();
    expect(services.api.promotes.single.fromLevels, {'11': 1});
  });

  test('a sheet closed while it saves still takes the ticks off', () async {
    final api = services.api;
    if (await api.login(email: 'sri@abacus.test', password: 'right password') case Ok(:final value)) {
      api.session.setToken(value.token);
    }
    var ticksOff = 0;
    final viewModel = QuickPromoteViewModel(
      studentsRepository: StudentsRepository(apiClient: api, changes: AcademyChanges()),
      students: [promotionCandidate(id: 11, name: 'Anu', level: 1, active: true)],
      onPromoted: () => ticksOff += 1,
    );
    final run = viewModel.promote.execute('Term 1');
    viewModel.dispose();
    await run;
    expect(api.promotes, hasLength(1));
    expect(ticksOff, 1, reason: 'or the next Promote moves Anu twice');
  });

  testWidgets('Cancel closes the dialog and keeps the ticks', (tester) async {
    await openPromote(tester);
    await tick(tester, 11);
    await tester.tap(find.byKey(const Key('promote-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-dialog')), findsNothing);
    expect(find.text('1 selected'), findsOneWidget);
    expect(services.api.promotes, isEmpty);
  });

  testWidgets("with an ended plan Promote stays, and shows the server's reason with Renew", (tester) async {
    services.api.academies.first.standing = 'expired';
    services.api.refusePlanEnded('POST /promote', 'promote students');
    await openPromote(tester);
    await tick(tester, 11);
    expect(find.byKey(const Key('promote-open')), findsOneWidget);

    await tester.tap(find.byKey(const Key('promote-open')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('promote-reason')), 'Term 1');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();

    expect(find.textContaining("you can't promote students"), findsOneWidget);
    expect(find.byKey(const Key('promote-dialog')), findsOneWidget, reason: 'the dialog stays open');
    await tester.tap(find.byKey(const Key('offer-renew')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Renew plan'), findsOneWidget, reason: 'Renew opens Renew');
  });

  testWidgets('Messages is the fifth tab, with search, kind and date filters (#142)', (tester) async {
    services.api.familyMessages.addAll([
      FakeFamilyMessage(id: 1, academyId: 1, studentName: 'Anu', triggerWords: 'Assessment sent'),
      FakeFamilyMessage(id: 2, academyId: 1, studentName: 'Anitha', triggerWords: 'Assessment reminder', status: 'failed'),
      FakeFamilyMessage(id: 3, academyId: 2, studentName: 'Arun', triggerWords: 'Assessment sent'),
    ]);
    await openPromote(tester);
    expect(find.byKey(const Key('promote-messages')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('family-message-1')), findsOneWidget);
    expect(find.byKey(const Key('family-message-2')), findsOneWidget);
    expect(find.text('Assessment sent'), findsOneWidget, reason: 'the kind as a badge');
    expect(find.textContaining('Not sent'), findsOneWidget);
    expect(find.textContaining('Arun'), findsNothing, reason: "another academy's message");

    await tester.tap(find.byKey(const Key('family-messages-kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assessment reminder').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('family-message-1')), findsNothing);
    expect(find.byKey(const Key('family-message-2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('family-messages-kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All kinds').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('family-messages-search')), 'Anitha');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('family-message-1')), findsNothing);
    expect(find.byKey(const Key('family-message-2')), findsOneWidget);
  });

  testWidgets('with no messages yet the log says so', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Messages'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('family-messages-empty')), findsOneWidget);
  });

  testWidgets('test picker searches by name and Last 3 tests picks newest three', (tester) async {
    services.api.assessments.addAll([
      FakeAssessment(
        id: 11,
        academyId: 1,
        name: 'Monthly Nov',
        status: AssessmentStatus.closed,
        endsAt: DateTime.utc(2026, 11, 10, 14, 30),
      ),
      FakeAssessment(
        id: 12,
        academyId: 1,
        name: 'Monthly Dec',
        status: AssessmentStatus.closed,
        endsAt: DateTime.utc(2026, 12, 20, 14, 30),
      ),
    ]);
    await openPromote(tester);
    await tester.tap(find.byKey(const Key('promote-tests')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('promote-tests-search')), 'Monthly');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('promote-test-12')), findsOneWidget);
    expect(find.byKey(const Key('promote-test-11')), findsOneWidget);
    expect(find.byKey(const Key('promote-test-9')), findsNothing);

    await tester.tap(find.byKey(const Key('promote-tests-search-clear')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-tests-last3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('promote-tests-done')));
    await tester.pumpAndSettle();

    expect(find.text('Tests (3)'), findsOneWidget);
    // Newest 3 are 10 (2027-01-18), 12 (2026-12-20), 9 (2026-12-10).
    expect(services.api.promoteQueries.last['assessmentIds'], '9,10,12');
  });

  testWidgets('search filters by name or roll no and keeps ticks', (tester) async {
    await openPromote(tester);

    // Tick Anu (id 11, rollNo R-11).
    await tester.tap(find.byKey(const Key('promote-student-11')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-open')), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);

    // Search by another student's roll number so Anu is hidden.
    await tester.enterText(find.byKey(const Key('promote-search')), 'R-13');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('promote-student-11')), findsNothing);
    expect(find.byKey(const Key('promote-student-13')), findsOneWidget);
    // Ticked bar stays visible because Anu is still ticked.
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('promote-search-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('promote-student-11')), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);
  });
}
