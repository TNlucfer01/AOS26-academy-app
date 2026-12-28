// AOS26: widget tests for Edit, Send login again and Delete on the student
// page (ticket #11), run against the fake API client (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openStudent(WidgetTester tester, int id) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('student-$id')));
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    // Edit, Change level and Send login are buttons on the page (#143).
    if (!const ['student-edit', 'student-change-level', 'student-login'].contains(item)) {
      await tester.tap(find.byKey(const Key('student-menu')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(Key(item)));
    await tester.pumpAndSettle();
  }

  testWidgets("Edit saves the student's details", (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-edit');
    await tester.enterText(find.byKey(const Key('edit-name')), 'Anitha R');
    await tester.enterText(find.byKey(const Key('edit-phone')), '9876500000');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    expect(find.text('Anitha R'), findsWidgets, reason: 'the page reloaded with the new name');
    expect(find.textContaining('9876500000'), findsOneWidget);
  });

  testWidgets("Edit shows the server's field error", (tester) async {
    services.api.refuse(
      'PUT /students/13',
      status: 400,
      code: ApiErrorCodes.invalid,
      message: 'Enter a valid email.',
      field: 'email',
    );
    await openStudent(tester, 13);
    await menu(tester, 'student-edit');
    await tester.enterText(find.byKey(const Key('edit-email')), 'not an email');
    await tester.enterText(find.byKey(const Key('edit-name')), 'Anitha R');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('edit-email'))).focusNode!.hasFocus,
      isTrue,
      reason: 'the cursor goes to the field with the problem',
    );
  });

  testWidgets('Back asks first only when something changed', (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-edit');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit-name')), findsNothing, reason: 'nothing changed, so it leaves at once');

    await menu(tester, 'student-edit');
    await tester.enterText(find.byKey(const Key('edit-name')), 'Anitha R');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flow-discard-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flow-discard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit-name')), findsNothing);
    expect(find.text('Anitha R'), findsNothing, reason: 'the change was not saved');
  });

  testWidgets('Send login again shows the new password once', (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-login');
    expect(find.byKey(const Key('login-once')), findsOneWidget);
    expect(find.text(services.api.studentPasswords[13]!), findsOneWidget);
  });

  testWidgets('Delete needs the name typed exactly, then returns to the list', (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-delete');

    await tester.enterText(find.byKey(const Key('delete-name')), 'anitha');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byKey(const Key('delete-confirm'))).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('delete-name')), 'Anitha');
    await tester.pump();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Anitha is deleted.'), findsOneWidget);
    expect(find.byKey(const Key('students-search')), findsOneWidget, reason: 'back on Students');
    expect(find.byKey(const Key('student-13')), findsNothing);
  });

  testWidgets('a student who cannot be deleted has no Delete item in the menu', (tester) async {
    await openStudent(tester, 11); // Anu has assessment attempts
    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-delete')), findsNothing);
  });
}
