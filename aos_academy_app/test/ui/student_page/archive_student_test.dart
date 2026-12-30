// AOS26: archive and unarchive a student (tickets #92 and #93, A-07, AD-21), run
// against the fake API client (seam 2). The server decides and words every
// refusal; the app shows the reason as it is.

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openStudents(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 2000));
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
  }

  Future<void> chooseFromMenu(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('Archive from the menu asks first, then the page shows it is archived', (tester) async {
    await openStudent(tester, 13);
    await chooseFromMenu(tester, 'student-archive');

    expect(find.text('Make Anitha inactive?'), findsOneWidget);
    for (final line in [
      "They can't log in.",
      'You get one student place back.',
      "They leave tests they haven't started, and those credits come back.",
      "They leave competitions that aren't paid for.",
      'Their results are kept.',
    ]) {
      expect(find.text(line), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('archive-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Anitha is now inactive.'), findsOneWidget);
    expect(find.byKey(const Key('student-archived-banner')), findsOneWidget);
    expect(find.text('Inactive since 20 Dec 2026'), findsOneWidget);
    expect(find.text('R-13 · Inactive'), findsOneWidget);

    // The menu now offers Unarchive instead of Archive.
    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-archive')), findsNothing);
    expect(find.byKey(const Key('student-unarchive')), findsOneWidget);
  });

  testWidgets('Cancel leaves the student as they were', (tester) async {
    await openStudent(tester, 13);
    await chooseFromMenu(tester, 'student-archive');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-archived-banner')), findsNothing);
    expect(services.api.students.firstWhere((s) => s.student.id == 13).student.status.wire, 'active');
  });

  testWidgets('Unarchive brings them back', (tester) async {
    services.api.students.firstWhere((s) => s.student.id == 13).archive(DateTime.utc(2026, 12, 20, 5));
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('students-status-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-status-archived')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();

    await chooseFromMenu(tester, 'student-unarchive');
    expect(find.text('Anitha is active again.'), findsOneWidget);
    expect(find.byKey(const Key('student-archived-banner')), findsNothing);
  });

  testWidgets('Unarchive at the student limit shows the server reason', (tester) async {
    services.api.students.firstWhere((s) => s.student.id == 13).archive(DateTime.utc(2026, 12, 20, 5));
    services.api.refuse(
      'POST /students/13/unarchive',
      code: ApiErrorCodes.studentLimit,
      message: "You're at 2 of 2 students. Make someone inactive or buy extras first.",
      details: const {
        'offers': ['buy_addon', 'change_package'],
      },
    );
    await openStudents(tester);
    await tester.tap(find.byKey(const Key('students-status-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-status-archived')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('student-13')));
    await tester.pumpAndSettle();

    await chooseFromMenu(tester, 'student-unarchive');
    expect(
      find.text("You're at 2 of 2 students. Make someone inactive or buy extras first."),
      findsOneWidget,
    );
    expect(find.byKey(const Key('student-archived-banner')), findsOneWidget);
  });

  testWidgets('a student who cannot be archived gets the server reason, not the dialog', (tester) async {
    services.api.students.firstWhere((s) => s.student.id == 13).archiveBlockedReason =
        'Anitha has a paid place in Winter Cup. You can make them inactive after its results are out.';
    await openStudent(tester, 13);
    await chooseFromMenu(tester, 'student-archive');
    expect(find.text('Make Anitha inactive?'), findsNothing);
    expect(find.text("Can't make Anitha inactive yet"), findsOneWidget);
    expect(
      find.text('Anitha has a paid place in Winter Cup. You can make them inactive after its results are out.'),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(services.api.students.firstWhere((s) => s.student.id == 13).student.status.wire, 'active');
  });

  testWidgets('Students hides Archived students; the Archived chip shows them', (tester) async {
    services.api.students.firstWhere((s) => s.student.id == 13).archive(DateTime.utc(2026, 12, 20, 5));
    await openStudents(tester);
    expect(find.byKey(const Key('student-13')), findsNothing);
    await tester.tap(find.byKey(const Key('students-status-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Inactive 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('students-status-archived')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-13')), findsOneWidget);
    expect(find.byKey(const Key('student-11')), findsNothing);
  });
}
