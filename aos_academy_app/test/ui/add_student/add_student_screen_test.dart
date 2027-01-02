// AOS26: widget tests for A-07 Add student and Approve (ticket #9), run
// against the fake API client (seam 2).

import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../testing/actions.dart';
import '../../../testing/app.dart';

void main() {
  late FakeServices services;

  setUp(() => services = FakeServices());

  Future<void> openAdd(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('students-add')));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, {String name = 'Divya'}) async {
    await tester.enterText(find.byKey(const Key('add-name')), name);
    await tester.enterText(find.byKey(const Key('add-father')), 'Kumar');
    await tester.enterText(find.byKey(const Key('add-mother')), 'Lata');
    await tester.enterText(find.byKey(const Key('add-phone')), '9876543210');
    await tester.enterText(find.byKey(const Key('add-email')), 'parent@test.local');
    await tester.tap(find.byKey(const Key('add-level')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Level 3').last);
    await tester.pumpAndSettle();
  }

  testWidgets('fields come in Student, Parents and Contact groups; WhatsApp says the login goes there (AD-35)', (tester) async {
    await openAdd(tester);
    for (final g in ['STUDENT', 'PARENTS', 'CONTACT']) {
      expect(find.text(g), findsOneWidget);
    }
    final level = tester.getTopLeft(find.byKey(const Key('add-level'))).dy;
    final father = tester.getTopLeft(find.byKey(const Key('add-father'))).dy;
    expect(level, lessThan(father), reason: 'Level sits with the student, above the parents');
    expect(find.text('The login is sent to this number.'), findsOneWidget);
    expect(find.text('All fields are required.'), findsOneWidget);
    expect(find.textContaining('*'), findsNothing);
  });

  group('WhatsApp is the same number', () {
    const tick = Key('add-whatsapp-same-as-phone');
    const box = Key('add-whatsapp');

    Future<void> tapKey(WidgetTester tester, Key key) async {
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    (String, String) saved() => (services.api.students.last.parentPhone, services.api.students.last.whatsapp);

    testWidgets('starts ticked, and the last parent phone typed is saved as WhatsApp too', (tester) async {
      await openAdd(tester);
      expect(tester.widget<CheckboxListTile>(find.byKey(tick)).value, isTrue);
      expect(find.byKey(box), findsNothing);
      await fill(tester);
      await tester.enterText(find.byKey(const Key('add-phone')), '9000000001');
      await tapKey(tester, const Key('add-later'));
      expect(saved(), ('9000000001', '9000000001'));
    });

    testWidgets('unticked shows an empty box, needed, and its own number is saved', (tester) async {
      await openAdd(tester);
      await fill(tester);
      await tapKey(tester, tick);
      expect(tester.widget<TextField>(find.byKey(box)).controller!.text, isEmpty);
      expect(find.text('The login is sent to this number.'), findsNothing);
      await tapKey(tester, const Key('add-later'));
      expect(find.text('WhatsApp is required.'), findsOneWidget);
      await tester.enterText(find.byKey(box), '9000000002');
      await tapKey(tester, const Key('add-later'));
      expect(saved(), ('9876543210', '9000000002'));
    });

    testWidgets('ticked again, the number typed in the box before is not saved', (tester) async {
      await openAdd(tester);
      await fill(tester);
      await tapKey(tester, tick);
      await tapKey(tester, const Key('add-later'));
      await tester.enterText(find.byKey(box), '9000000002');
      await tapKey(tester, tick);
      expect(find.byKey(box), findsNothing);
      expect(find.text('WhatsApp is required.'), findsNothing, reason: 'about the box that is gone');
      await tapKey(tester, const Key('add-later'));
      expect(saved(), ('9876543210', '9876543210'));
    });

    testWidgets("the server's problem with WhatsApp shows under Parent phone while the box is hidden", (tester) async {
      services.api.refuse(
        'POST /students',
        status: 400,
        code: ApiErrorCodes.invalid,
        message: 'Enter a 10-digit WhatsApp number.',
        field: 'whatsapp',
      );
      await openAdd(tester);
      await fill(tester);
      await tapKey(tester, const Key('add-later'));
      final phone = find.byKey(const Key('add-phone'));
      expect(find.descendant(of: phone, matching: find.text('Enter a 10-digit WhatsApp number.')), findsOneWidget);
      expect(tester.widget<TextField>(phone).focusNode!.hasFocus, isTrue);
    });
  });

  testWidgets('Add and send login: the password shows once, then the list has the student', (tester) async {
    await openAdd(tester);
    await fill(tester);
    await tester.tap(find.byKey(const Key('add-approve')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-once')), findsOneWidget);
    final id = services.api.students.last.student.id;
    expect(find.text(services.api.studentPasswords[id]!), findsOneWidget);
    expect(find.text('WhatsApp · 98765 43210 · Sent'), findsOneWidget);

    await tester.tap(find.byKey(const Key('login-once-done')));
    await tester.pumpAndSettle();
    expect(find.text('Divya'), findsOneWidget, reason: 'back on Students, reloaded');
    expect(services.api.students.last.student.level, 3);
    expect(services.api.students.last.student.waitingApproval, isFalse);
  });

  testWidgets('Save for later: waiting approval, no login made', (tester) async {
    await openAdd(tester);
    await fill(tester);
    await tester.tap(find.byKey(const Key('add-later')));
    await tester.pumpAndSettle();
    expect(find.text('Divya is saved and waiting approval.'), findsOneWidget);
    expect(services.api.students.last.student.waitingApproval, isTrue);
    expect(services.api.studentPasswords, isEmpty);
  });

  testWidgets('Approve later from the row asks confirmation, then shows the login once', (tester) async {
    await pumpAcademyApp(tester, services);
    await logInAsSri(tester);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Students'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('student-approve-12'))); // Kavin, waiting
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('approve-confirm-dialog')), findsOneWidget);
    final cancel = tester.getRect(find.descendant(of: find.byKey(const Key('approve-confirm-dialog')), matching: find.byType(TextButton)));
    final approve = tester.getRect(find.byKey(const Key('approve-confirm')));
    expect(approve.center.dy, cancel.center.dy, reason: 'side by side, as in the design');
    expect(approve.left, greaterThan(cancel.right));
    expect(find.text('The login will be sent by WhatsApp to 98765 43210.'), findsOneWidget);

    // Cancelling leaves the student waiting without creating a login.
    await tester.tap(find.byKey(const Key('approve-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-approve-12')), findsOneWidget);

    // Confirming approves and shows the one-time login.
    await tester.tap(find.byKey(const Key('student-approve-12')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('approve-confirm')));
    await tester.pumpAndSettle();
    expect(find.text("Kavin's login"), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-once-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-approve-12')), findsNothing);
  });

  testWidgets('at the limit: the reason, with Buy add-on and Change package', (tester) async {
    services.api.refuse(
      'POST /students',
      code: ApiErrorCodes.studentLimit,
      message: 'You have used all your student places. Buy an add-on or change your package to add more.',
      details: const {
        'offers': ['buy_addon', 'change_package'],
      },
    );
    await openAdd(tester);
    await fill(tester);
    await tester.tap(find.byKey(const Key('add-approve')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('refusal-panel')), findsOneWidget);
    expect(find.textContaining('used all your student places'), findsOneWidget);
    expect(find.byKey(const Key('offer-buy_addon')), findsOneWidget);
    expect(find.byKey(const Key('offer-change_package')), findsOneWidget);
    await tester.tap(find.byKey(const Key('offer-buy_addon')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Buy extra students or credits'), findsOneWidget, reason: 'opens Buy extras, as in the prototype');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('offer-change_package')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Change package'), findsOneWidget);
  });

  testWidgets("the plan ends while adding: tapping shows the server's reason with Renew", (tester) async {
    services.api.refusePlanEnded('POST /students', 'add students');
    await openAdd(tester);
    await fill(tester);
    expect(find.byKey(const Key('add-approve')), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-approve')));
    await tester.pumpAndSettle();
    expect(find.textContaining("Your plan has ended, so you can't add students."), findsOneWidget);
    expect(find.byKey(const Key('offer-renew')), findsOneWidget);
  });

  group('on a phone-sized screen, where the form is longer than the screen', () {
    const height = 700.0;

    Future<void> openShort(WidgetTester tester) async {
      await openAdd(tester);
      await tester.binding.setSurfaceSize(const Size(400, height));
      await tester.pumpAndSettle();
    }

    Future<void> tapAdd(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('add-approve')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-approve')));
      await tester.pumpAndSettle();
    }

    void expectOnScreen(WidgetTester tester, String key) {
      final box = tester.getRect(find.byKey(Key(key)));
      final top = tester.getRect(find.byType(AppBar)).bottom;
      expect(box.top, greaterThanOrEqualTo(top), reason: '$key is not above the screen');
      expect(box.bottom, lessThanOrEqualTo(height), reason: '$key is not below the screen');
    }

    bool hasCursor(WidgetTester tester, String key) =>
        tester.widget<TextField>(find.byKey(Key(key))).focusNode!.hasFocus;

    testWidgets('a blank form goes up to Full name and puts the cursor in it', (tester) async {
      await openShort(tester);
      await tapAdd(tester);
      expectOnScreen(tester, 'add-name');
      expect(hasCursor(tester, 'add-name'), isTrue);
    });

    testWidgets('only the level missing goes to Level', (tester) async {
      await openShort(tester);
      for (final (key, words) in [
        ('add-name', 'Divya'),
        ('add-father', 'Kumar'),
        ('add-mother', 'Lata'),
        ('add-phone', '9876543210'),
        ('add-email', 'parent@test.local'),
      ]) {
        await tester.enterText(find.byKey(Key(key)), words);
      }
      await tapAdd(tester);
      expect(find.text('Choose a level.'), findsOneWidget);
      expectOnScreen(tester, 'add-level');
    });

    testWidgets("the server's problem with a field goes to that field", (tester) async {
      services.api.refuse(
        'POST /students',
        status: 400,
        code: ApiErrorCodes.invalid,
        message: "Enter the father's full name.",
        field: 'fatherName',
      );
      await openAdd(tester);
      await fill(tester);
      await tester.binding.setSurfaceSize(const Size(400, height));
      await tester.pumpAndSettle();
      await tapAdd(tester);
      expect(find.text("Enter the father's full name."), findsOneWidget);
      expectOnScreen(tester, 'add-father');
      expect(hasCursor(tester, 'add-father'), isTrue);
    });
  });

  testWidgets('Back with nothing filled in leaves at once', (tester) async {
    await openAdd(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flow-discard-dialog')), findsNothing);
    expect(find.byKey(const Key('add-name')), findsNothing);
  });

  testWidgets('Back after typing asks first: Keep editing stays, Discard leaves', (tester) async {
    await openAdd(tester);
    await tester.enterText(find.byKey(const Key('add-name')), 'Divya');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('flow-keep-editing')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const Key('add-name'))).controller?.text, 'Divya');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flow-discard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-name')), findsNothing);
    expect(find.byKey(const Key('students-search')), findsOneWidget, reason: 'back on Students');
  });

  testWidgets('Import from Excel after typing asks first, as Back does', (tester) async {
    await openAdd(tester);
    await tester.enterText(find.byKey(const Key('add-name')), 'Divya');
    await tester.tap(find.byKey(const Key('add-import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flow-keep-editing')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const Key('add-name'))).controller?.text, 'Divya');

    await tester.tap(find.byKey(const Key('add-import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flow-discard')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Import from Excel'), findsOneWidget);
  });

  testWidgets('an empty form flags every blank field without asking the server', (tester) async {
    await openAdd(tester);
    await tester.tap(find.byKey(const Key('add-later')));
    await tester.pumpAndSettle();
    expect(find.text('Full name is required.'), findsOneWidget);
    expect(find.text("Father's name is required."), findsOneWidget);
    expect(find.text('Fill this in.'), findsNothing); // the fake server's reply: never asked
  });
}
