// AOS26: widget tests for Change level with a reason (ticket #12), from the
// student page and from picked rows on Students, against the fake API (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/fakes/services/fake_api_client.dart';

/// Refuses only the move back to Level 2.
class _NoWayBackToLevel2 extends FakeApiClient {
  @override
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) async => toLevel == 2
      ? const Result.failure(ApiException(status: 500, code: 'BROKEN', message: 'Broken.'))
      : super.changeLevel(studentIds, toLevel: toLevel, reason: reason);
}

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openStudents(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
  }

  Future<void> openStudent(WidgetTester tester, int id) async {
    await openStudents(tester);
    await tester.tap(find.byKey(Key('student-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-change-level'))); // a button on the page (#143)
    await tester.pumpAndSettle();
  }

  Future<void> chooseLevel(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('change-level-to')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.pump(); // the typed reason turns the button on
    await tester.tap(find.byKey(const Key('change-level-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('one student: the new level shows on the page and the reason is sent', (tester) async {
    await openStudent(tester, 13); // Anitha, Level 2
    await chooseLevel(tester, 'Level 3');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Passed the Level 2 test');
    await save(tester);

    expect(find.text('Level changed.'), findsOneWidget);
    expect(find.byKey(const Key('change-level-sheet')), findsNothing);
    expect(find.text('Level 3'), findsWidgets, reason: 'the page reloaded with the change');
    final change = services.api.levelChanges.single;
    expect(change.studentIds, [13]);
    expect(change.toLevel, 3);
    expect(change.reason, 'Passed the Level 2 test');
  });

  testWidgets('a refusal about something the sheet has no box for is shown', (tester) async {
    services.api.refuse(
      'POST /students/level',
      code: 'STUDENT_ARCHIVED',
      message: 'Anitha is inactive. Make them active first to pick them.',
      field: 'studentIds',
    );
    await openStudent(tester, 13);
    await chooseLevel(tester, 'Level 3');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Passed the Level 2 test');
    await save(tester);
    expect(find.text('Anitha is inactive. Make them active first to pick them.'), findsOneWidget);
  });

  testWidgets("the student's own level is not offered", (tester) async {
    await openStudent(tester, 13);
    await tester.tap(find.byKey(const Key('change-level-to')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(DropdownMenuItem<int>, 'Level 2'), findsNothing);
    expect(find.widgetWithText(DropdownMenuItem<int>, 'Pre-level'), findsWidgets);
    expect(find.widgetWithText(DropdownMenuItem<int>, 'Level 8'), findsWidgets);
  });

  testWidgets('the button is grey until a level and a reason are filled in', (tester) async {
    bool enabled() => tester.widget<FilledButton>(find.byKey(const Key('change-level-save'))).onPressed != null;
    Future<void> typeReason(String words) async {
      await tester.enterText(find.byKey(const Key('change-level-reason')), words);
      await tester.pump();
    }

    await openStudent(tester, 13);
    expect(enabled(), isFalse);
    await typeReason('Passed');
    expect(enabled(), isFalse, reason: 'no level yet');
    await typeReason('   ');
    await chooseLevel(tester, 'Level 3');
    expect(enabled(), isFalse, reason: 'spaces are not a reason');
    await typeReason('Passed');
    expect(enabled(), isTrue);
  });

  testWidgets("an ended plan shows the server's reason with Renew", (tester) async {
    services.api.academies.first.standing = 'expired';
    services.api.refusePlanEnded('POST /students/level', 'change levels');
    await openStudent(tester, 13);
    await chooseLevel(tester, 'Level 3');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Passed');
    await save(tester);

    expect(find.textContaining("you can't change levels"), findsOneWidget);
    expect(find.text('Renew'), findsOneWidget);
    expect(find.byKey(const Key('change-level-sheet')), findsOneWidget, reason: 'the sheet stays open');
  });

  testWidgets('press and hold picks rows, then one change moves them all', (tester) async {
    await openStudents(tester);
    await tester.longPress(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byKey(const Key('students-add')), findsNothing);

    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget, reason: 'a tap picks while picking');

    await tester.tap(find.byKey(const Key('students-change-level')));
    await tester.pumpAndSettle();
    expect(find.text('Change level for 2 students'), findsOneWidget);
    await chooseLevel(tester, 'Level 4');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Moved up together');
    await save(tester);

    expect(find.text('Level changed for 2 students.'), findsOneWidget);
    expect(find.byKey(const Key('students-selection')), findsNothing, reason: 'picking ends');
    expect(services.api.students.firstWhere((s) => s.student.id == 11).student.level, 4);
    expect(services.api.students.firstWhere((s) => s.student.id == 13).student.level, 4);
    expect(services.api.levelChanges.single.studentIds, [11, 13]);
  });

  testWidgets('closing the picking bar drops the picks', (tester) async {
    await openStudents(tester);
    await tester.longPress(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-selection-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('students-selection')), findsNothing);
    expect(find.byKey(const Key('students-search')), findsOneWidget);
  });

  testWidgets('Undo on the message puts each student back on their old level (#132)', (tester) async {
    await openStudents(tester);
    final oldLevels = {
      for (final id in [11, 13]) id: services.api.students.firstWhere((s) => s.student.id == id).student.level,
    };
    await tester.longPress(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-change-level')));
    await tester.pumpAndSettle();
    await chooseLevel(tester, 'Level 5');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Trying it');
    await save(tester);

    await tester.tap(find.byKey(const Key('message-undo')));
    await tester.pumpAndSettle();
    expect(find.text('Level change undone.'), findsOneWidget);
    for (final e in oldLevels.entries) {
      expect(services.api.students.firstWhere((s) => s.student.id == e.key).student.level, e.value);
    }
    expect(services.api.levelChanges.skip(1).every((c) => c.reason == 'Undo'), isTrue);
  });

  testWidgets('one student: Undo moves them back from the student page (#132)', (tester) async {
    await openStudent(tester, 13); // Anitha, Level 2
    await chooseLevel(tester, 'Level 3');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Passed');
    await save(tester);
    await tester.tap(find.byKey(const Key('message-undo')));
    await tester.pumpAndSettle();
    expect(services.api.levelChanges.last.toLevel, 2);
    expect(services.api.levelChanges.last.studentIds, [13]);
  });

  Future<void> pickBothThenFilterToLevel1(WidgetTester tester) async {
    await openStudents(tester);
    await tester.longPress(find.byKey(const Key('student-11'))); // Anu, Level 1
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-13'))); // Anitha, Level 2
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-level-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-level-menu-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-13')), findsNothing);
    expect(find.text('2 selected'), findsOneWidget);
  }

  testWidgets('Undo also restores a picked student the filter hides', (tester) async {
    await pickBothThenFilterToLevel1(tester);
    await tester.tap(find.byKey(const Key('students-change-level')));
    await tester.pumpAndSettle();
    await chooseLevel(tester, 'Level 5');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Trying it');
    await save(tester);
    await tester.tap(find.byKey(const Key('message-undo')));
    await tester.pumpAndSettle();

    int levelOf(int id) => services.api.students.firstWhere((s) => s.student.id == id).student.level;
    expect((levelOf(11), levelOf(13)), (1, 2));
  });

  testWidgets('Promote also moves a picked student the filter hides', (tester) async {
    await pickBothThenFilterToLevel1(tester);
    await tester.tap(find.byKey(const Key('students-promote')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('promote-reason')), 'Term 1');
    await tester.tap(find.byKey(const Key('promote-confirm')));
    await tester.pumpAndSettle();
    expect(services.api.promotes.single.studentIds, unorderedEquals([11, 13]));
  });

  testWidgets('an undo that only partly works says how many are back', (tester) async {
    services = FakeServices(api: _NoWayBackToLevel2());
    await openStudents(tester);
    await tester.longPress(find.byKey(const Key('student-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-change-level')));
    await tester.pumpAndSettle();
    await chooseLevel(tester, 'Level 5');
    await tester.enterText(find.byKey(const Key('change-level-reason')), 'Trying it');
    await save(tester);
    await tester.tap(find.byKey(const Key('message-undo')));
    await tester.pumpAndSettle();
    expect(find.text('Undone for 1 of 2 students. Change the others again from the student page.'), findsOneWidget);
  });
}
