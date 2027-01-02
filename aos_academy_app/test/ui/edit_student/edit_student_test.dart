// AOS26: widget tests for Edit, Send login again and Delete on the student
// page (ticket #11), run against the fake API client (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/ui/core/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';
import '../../../testing/models/fake_students.dart';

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
    expect(find.text('Anitha R is saved.'), findsOneWidget);
    expect(find.textContaining('98765 00000'), findsOneWidget);
    expect(services.api.students.firstWhere((s) => s.student.id == 13).parentPhone, '9876500000',
        reason: 'saved as plain digits');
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

  group('WhatsApp is the same number', () {
    const tick = Key('edit-whatsapp-same-as-phone');
    const box = Key('edit-whatsapp');
    FakeStudent anitha() => services.api.students.firstWhere((s) => s.student.id == 13);

    Future<void> openEdit(WidgetTester tester, {required String phone, required String whatsapp}) async {
      anitha()
        ..parentPhone = phone
        ..whatsapp = whatsapp;
      await openStudent(tester, 13);
      await menu(tester, 'student-edit');
    }

    Future<void> tapKey(WidgetTester tester, Key key) async {
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    bool? isTicked(WidgetTester tester) => tester.widget<CheckboxListTile>(find.byKey(tick)).value;

    testWidgets('ticked when the saved numbers match; a new parent phone changes both', (tester) async {
      await openEdit(tester, phone: '9876543210', whatsapp: '9876543210');
      expect(isTicked(tester), isTrue);
      expect(find.byKey(box), findsNothing);
      await tester.enterText(find.byKey(const Key('edit-phone')), '9000000001');
      await tapKey(tester, const Key('edit-save'));
      expect((anitha().parentPhone, anitha().whatsapp), ('9000000001', '9000000001'));
    });

    testWidgets('unticked when they differ; a new parent phone leaves WhatsApp alone', (tester) async {
      await openEdit(tester, phone: '9876543210', whatsapp: '9000000002');
      expect(isTicked(tester), isFalse);
      expect(tester.widget<TextField>(find.byKey(box)).controller!.text, '9000000002');
      await tester.enterText(find.byKey(const Key('edit-phone')), '9000000001');
      await tapKey(tester, const Key('edit-save'));
      expect((anitha().parentPhone, anitha().whatsapp), ('9000000001', '9000000002'));
    });

    testWidgets('unticked when neither number is saved', (tester) async {
      await openEdit(tester, phone: '', whatsapp: '');
      expect(isTicked(tester), isFalse);
      expect(find.byKey(box), findsOneWidget);
    });

    testWidgets('ticking saves the parent phone, not the old WhatsApp, and Back asks first', (tester) async {
      await openEdit(tester, phone: '9876543210', whatsapp: '9000000002');
      await tapKey(tester, tick);
      expect(find.byKey(box), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapKey(tester, const Key('flow-keep-editing'));
      await tapKey(tester, const Key('edit-save'));
      expect((anitha().parentPhone, anitha().whatsapp), ('9876543210', '9876543210'));
    });

    testWidgets('unticking shows an empty box and its own number is saved', (tester) async {
      await openEdit(tester, phone: '9876543210', whatsapp: '9876543210');
      await tapKey(tester, tick);
      expect(tester.widget<TextField>(find.byKey(box)).controller!.text, isEmpty);
      await tester.enterText(find.byKey(box), '9000000002');
      await tapKey(tester, const Key('edit-save'));
      expect((anitha().parentPhone, anitha().whatsapp), ('9876543210', '9000000002'));
    });

    testWidgets("the server's problem with WhatsApp shows under Parent phone while the box is hidden", (tester) async {
      services.api.refuse(
        'PUT /students/13',
        status: 400,
        code: ApiErrorCodes.invalid,
        message: 'Enter a 10-digit WhatsApp number.',
        field: 'whatsapp',
      );
      await openEdit(tester, phone: '9876543210', whatsapp: '9876543210');
      await tapKey(tester, const Key('edit-save'));
      final phone = find.byKey(const Key('edit-phone'));
      expect(find.descendant(of: phone, matching: find.text('Enter a 10-digit WhatsApp number.')), findsOneWidget);
      expect(tester.widget<TextField>(phone).focusNode!.hasFocus, isTrue);
    });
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

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  bool? ticked(WidgetTester tester, String channel) =>
      tester.widget<CheckboxListTile>(find.byKey(Key('send-login-$channel'))).value;

  testWidgets("Send login asks where, with the server's channel ticked, then shows the password once", (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-login');
    expect((ticked(tester, 'email'), ticked(tester, 'whatsapp')), (false, true));
    expect(find.text('parent@test.local'), findsOneWidget);
    expect(services.api.loginSendBy, isEmpty, reason: 'nothing goes before Send login');

    await tap(tester, 'send-login-confirm');
    expect(services.api.loginSendBy, [
      ['whatsapp'],
    ]);
    expect(find.byKey(const Key('login-once')), findsOneWidget);
    expect(find.text(services.api.studentPasswords[13]!), findsOneWidget);
    expect(find.text('WhatsApp · 98765 43210 · Sent'), findsOneWidget);
  });

  testWidgets('Send login goes by email and WhatsApp when both are ticked', (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-login');
    await tap(tester, 'send-login-email');
    await tap(tester, 'send-login-confirm');
    expect(services.api.loginSendBy.single, unorderedEquals(['email', 'whatsapp']));
  });

  testWidgets('Send login with nothing ticked only shows the login', (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-login');
    expect(find.byKey(const Key('send-login-only-here')), findsNothing);
    await tap(tester, 'send-login-whatsapp');
    expect(find.byKey(const Key('send-login-only-here')), findsOneWidget);
    await tap(tester, 'send-login-confirm');
    expect(services.api.loginSendBy.single, isEmpty);
    expect(find.byKey(const Key('login-once')), findsOneWidget);
  });

  testWidgets('Cancel on Send login changes nothing', (tester) async {
    await openStudent(tester, 13);
    await menu(tester, 'student-login');
    await tap(tester, 'send-login-cancel');
    expect(services.api.loginSendBy, isEmpty);
    expect(services.api.studentPasswords, isEmpty);
    expect(find.byKey(const Key('login-once')), findsNothing);
  });

  testWidgets('a parent with no email saved cannot be sent one', (tester) async {
    services.api.loginChannels = const ['email', 'whatsapp'];
    services.api.students.firstWhere((s) => s.student.id == 13).email = '';
    await openStudent(tester, 13);
    await menu(tester, 'student-login');
    expect((ticked(tester, 'email'), ticked(tester, 'whatsapp')), (false, true));
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('send-login-email'))).onChanged, isNull);
  });

  testWidgets('Delete needs the name typed exactly, then returns to the list', (tester) async {
    await openStudent(tester, 13);
    await tester.tap(find.byKey(const Key('student-menu')));
    await tester.pumpAndSettle();
    expect(find.byType(PopupMenuDivider), findsOneWidget, reason: 'Delete stands apart');
    expect(tester.widget<Text>(find.text('Delete')).style?.color, AppColors.textDanger);
    await tester.tap(find.byKey(const Key('student-delete')));
    await tester.pumpAndSettle();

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
